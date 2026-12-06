"""Export Home's walk graph from the same Tiled map as forest.png.
Run: python3 tool/export_home_island_navigation.py
Only full interior ground cells are walkable; border/elevation decorations are
excluded. Foot-space checks prevent crossing the map's collision rectangles.
"""
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

SOURCE = Path("assets/tiles/forest.tmx")
DEST = Path("assets/data/campaign/home_island_navigation.json")
TILE = 64
FOOT_RADIUS = 12
# These are full floor cells in this map's two flat terrain tilesets.
GROUND_IDS = {"land": {49}, "flat_1": {44}}
root = ET.parse(SOURCE).getroot()
width = int(root.get("width"))
floors = set()
land_tiles = set()
for layer in root.findall("layer"):
    allowed = GROUND_IDS.get(layer.get("name"), set())
    if not allowed:
        continue
    values = [int(v.strip()) for v in layer.find("data").text.split(",") if v.strip()]
    for index, gid in enumerate(values):
        if layer.get("name") == "land" and gid != 0:
            land_tiles.add((index % width, index // width))
        if gid in allowed:
            floors.add((index % width, index // width))

# Match ElevationGrid: platform interiors form height regions; stair cells
# connect regions. Do not let decorative routes cross an unmarked cliff lip.
first_gid = next(int(t.get("firstgid")) for t in root.findall("tileset")
                 if t.get("source") == "elevation.tsx")
levels = {}
stairs = set()
level = 0
for layer in root.findall("layer"):
    values = [int(v.strip()) & 0x0fffffff
              for v in layer.find("data").text.split(",") if v.strip()]
    if not any(first_gid <= gid < first_gid+32 for gid in values):
        continue
    level += 1
    for index,gid in enumerate(values):
        local = gid-first_gid
        key = (index % width,index // width)
        if 0 <= local < 12:
            levels[key] = level
            stairs.discard(key)
        elif 24 <= local < 32:
            stairs.add(key)
def connected(a,b):
    return levels.get(a,0) == levels.get(b,0) or a in stairs or b in stairs

# Duplicate collision groups exist in forest.tmx; deduplicate the rectangles.
walls = {
    tuple(float(obj.get(key, 0)) for key in ("x", "y", "width", "height"))
    for group in root.findall("objectgroup") if group.get("name") == "collisions"
    for obj in group.findall("object")
}
def clear(a, b):
    left = min(a[0], b[0]) - FOOT_RADIUS
    top = min(a[1], b[1]) - FOOT_RADIUS
    right = max(a[0], b[0]) + FOOT_RADIUS
    bottom = max(a[1], b[1]) + FOOT_RADIUS
    return not any(left < x+w and right > x and top < y+h and bottom > y
                   for x,y,w,h in walls)

points = {(x,y): (x*TILE+TILE/2, y*TILE+TILE/2) for x,y in floors}
points = {key:p for key,p in points.items() if clear(p,p)}
edges = {}
for key, point in points.items():
    x,y = key
    edges[key] = [
        other for other in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]
        if other in points and connected(key,other) and clear(point,points[other])
    ]
# Use the largest connected region so no hero spawns on an isolated ledge.
remaining = set(points)
regions = []
while remaining:
    todo = [min(remaining)]
    region = set()
    while todo:
        key = todo.pop()
        if key in region:
            continue
        region.add(key)
        todo.extend(other for other in edges[key] if other not in region)
    remaining -= region
    regions.append(region)
region = max(regions, key=len)
keys = sorted(region, key=lambda k:(k[1],k[0]))
indices = {key:i for i,key in enumerate(keys)}
data = {
    "source": str(SOURCE),
    "source_sha256": hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
    "tile_size": TILE,
    "bounds": [
        (min(x for x,y in land_tiles)-1)*TILE,
        (min(y for x,y in land_tiles)-1)*TILE,
        (max(x for x,y in land_tiles)-min(x for x,y in land_tiles)+3)*TILE,
        (max(y for x,y in land_tiles)-min(y for x,y in land_tiles)+3)*TILE,
    ],
    "nodes": [
        {"x":points[k][0],"y":points[k][1],
         "neighbors":[indices[n] for n in edges[k] if n in indices]}
        for k in keys
    ],
}
DEST.write_text(json.dumps(data, indent=2)+"\n")
print(f"Exported {len(keys)} connected safe ground nodes to {DEST}")

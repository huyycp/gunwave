/// Terrain edges supplement hand-drawn walls with two-way cliff boundaries.
/// Values are source-map tile levels; stairs explicitly connect those levels.
class ElevationGrid {
  ElevationGrid({required this.width, required this.height})
    : levels = List<int>.filled(width * height, 0);

  final int width;
  final int height;
  final List<int> levels;
  final Set<int> stairs = {};

  /// Tiny Swords elevation.tsx: zero-based tiles 0..11 are upper surfaces;
  /// 12..23 are cliff faces; 24..31 are the stair variants.
  void addLayer(
    List<List<int>> gids, {
    required int firstGid,
    required int level,
    int offsetX = 0,
    int offsetY = 0,
  }) {
    for (var y = 0; y < gids.length; y++) {
      for (var x = 0; x < gids[y].length; x++) {
        final mapX = x + offsetX;
        final mapY = y + offsetY;
        if (mapX < 0 || mapY < 0 || mapX >= width || mapY >= height) continue;
        final local = gids[y][x] - firstGid;
        final index = mapY * width + mapX;
        if (local >= 0 && local < 12) {
          levels[index] = level;
          // A higher platform may cover stairs on a lower layer.
          stairs.remove(index);
        } else if (local >= 24 && local < 32) {
          stairs.add(index);
        }
      }
    }
  }

  /// Emit each interior edge once. Thickness is centered on the terrain seam,
  /// so the same obstacle is solid from either side.
  Iterable<({double x, double y, double width, double height})> walls({
    required double tileSize,
  }) sync* {
    const thickness = 1.0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final here = y * width + x;
        if (x + 1 < width && _blocks(here, here + 1)) {
          yield (
            x: (x + 1) * tileSize - thickness / 2,
            y: y * tileSize,
            width: thickness,
            height: tileSize,
          );
        }
        if (y + 1 < height && _blocks(here, here + width)) {
          yield (
            x: x * tileSize,
            y: (y + 1) * tileSize - thickness / 2,
            width: tileSize,
            height: thickness,
          );
        }
      }
    }
  }

  bool _blocks(int a, int b) =>
      levels[a] != levels[b] && !stairs.contains(a) && !stairs.contains(b);
}

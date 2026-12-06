import 'dart:ui';

import 'package:flame_tiled/flame_tiled.dart';
import 'package:gunwave/views/game/components/sub_components/elevation_grid.dart';

/// Builds cliff seams from the elevation surfaces in the map, in draw order.
/// Maps without the Tiny Swords elevation tileset keep their existing walls.
abstract final class TerrainCollisionBuilder {
  static List<Rect> build(TiledMap map, {required double tileSize}) {
    final elevation = map.tilesets
        .where(
          (set) => set.name == 'elevation' || set.source == 'elevation.tsx',
        )
        .firstOrNull;
    final firstGid = elevation?.firstGid;
    if (firstGid == null) return const [];
    final grid = ElevationGrid(width: map.width, height: map.height);
    var level = 0;
    for (final layer in map.layers.whereType<TileLayer>()) {
      final data = layer.tileData;
      if (data == null) continue;
      final gids = [
        for (final row in data) [for (final gid in row) gid.tile],
      ];
      if (!gids
          .expand((row) => row)
          .any((gid) => gid >= firstGid && gid < firstGid + 32)) {
        continue;
      }
      level++;
      grid.addLayer(
        gids,
        firstGid: firstGid,
        level: level,
        offsetX: layer.x + (layer.offsetX / map.tileWidth).round(),
        offsetY: layer.y + (layer.offsetY / map.tileHeight).round(),
      );
    }
    return [
      for (final wall in grid.walls(tileSize: tileSize))
        Rect.fromLTWH(wall.x, wall.y, wall.width, wall.height),
    ];
  }
}

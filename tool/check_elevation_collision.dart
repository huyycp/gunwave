import 'dart:io';
import 'dart:convert';

import 'package:gunwave/views/game/components/sub_components/elevation_grid.dart';

void require(bool value, String message) {
  if (!value) throw StateError(message);
}

void main(List<String> args) {
  // A high floor with a stair opening to lower ground in the row below it.
  final grid = ElevationGrid(width: 5, height: 3);
  grid.addLayer(
    [
      [0, 1, 1, 1, 0],
      [0, 0, 29, 0, 0],
      [0, 0, 0, 0, 0],
    ],
    firstGid: 1,
    level: 1,
  );
  final walls = grid.walls(tileSize: 64).toList();
  bool crosses(double x, double y) => walls.any(
    (w) => x >= w.x && x <= w.x + w.width && y >= w.y && y <= w.y + w.height,
  );
  require(crosses(96, 64), 'Cliff descending seam is absent');
  require(crosses(224, 64), 'Other cliff seam is absent');
  require(!crosses(160, 64), 'Top stair entry is blocked');
  require(!crosses(160, 128), 'Bottom stair exit is blocked');
  require(crosses(64, 32) && crosses(256, 32), 'Side cliff seam is absent');
  require(
    walls.every((w) => w.width == 1 || w.height == 1),
    'Unexpected wall area',
  );
  final shifted = ElevationGrid(width: 4, height: 3)
    ..addLayer(
      [
        [101],
      ],
      firstGid: 101,
      level: 2,
      offsetX: 2,
      offsetY: 1,
    );
  require(shifted.levels[6] == 2, 'Tileset or layer offset was ignored');
  final face = ElevationGrid(width: 2, height: 1)
    ..addLayer(
      [
        [1, 13],
      ],
      firstGid: 1,
      level: 1,
    );
  require(
    face.levels[0] == 1 && face.levels[1] == 0,
    'Cliff face became upper floor',
  );

  if (args.isNotEmpty) {
    final data =
        jsonDecode(File(args.first).readAsStringSync()) as Map<String, dynamic>;
    final actual = ElevationGrid(
      width: data['width'] as int,
      height: data['height'] as int,
    );
    var level = 0;
    final first = data['first_gid'] as int;
    for (final raw in data['layers'] as List) {
      final layer = [
        for (final row in raw as List) List<int>.from(row as List),
      ];
      if (!layer
          .expand((r) => r)
          .any((gid) => gid >= first && gid < first + 32)) {
        continue;
      }
      actual.addLayer(layer, firstGid: first, level: ++level);
    }
    final actualWalls = actual.walls(tileSize: 64).toList();
    bool blocked(double x, double y) => actualWalls.any(
      (w) => x >= w.x && x <= w.x + w.width && y >= w.y && y <= w.y + w.height,
    );
    require(
      actual.levels[11 * 50 + 20] == 2,
      'Central platform level was not read',
    );
    require(
      actual.levels[11 * 50 + 18] == 1,
      'Lower terrain level was not read',
    );
    for (final point in [
      (1216.0, 736.0),
      (1472.0, 736.0),
      (1312.0, 640.0),
      (1248.0, 832.0),
    ]) {
      require(
        blocked(point.$1, point.$2),
        'Actual forest cliff boundary missing: $point',
      );
    }
    require(!blocked(1312, 832), 'Actual forest top stair entry blocked');
    require(!blocked(1312, 896), 'Actual forest bottom stair exit blocked');
    stdout.writeln(
      'PASS: actual forest central platform cliffs and stair corridor.',
    );
  }
  stdout.writeln(
    'PASS: cliff seams on all four sides; stair entry/exit open; '
    'tileset offsets and face classification correct.',
  );
}

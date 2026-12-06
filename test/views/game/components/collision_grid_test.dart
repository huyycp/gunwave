import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/components/sub_components/collision_component.dart';
import 'package:gunwave/views/game/components/sub_components/collision_grid.dart';
import 'package:gunwave/views/game/components/sub_components/elevation_grid.dart';

void main() {
  group('AabbMovement', () {
    const wall = Rect.fromLTWH(100, 0, 20, 120);
    const floor = Rect.fromLTWH(0, 100, 160, 20);

    test('stops horizontal movement before a wall without tunneling', () {
      final result = AabbMovement.resolveHorizontal(
        left: 20,
        top: 20,
        width: 30,
        height: 40,
        delta: 100,
        obstacles: [wall],
      );
      expect(result, 70);
    });

    test('stops leftward movement at the right edge of a wall', () {
      final result = AabbMovement.resolveHorizontal(
        left: 140,
        top: 20,
        width: 30,
        height: 40,
        delta: -80,
        obstacles: [wall],
      );
      expect(result, 120);
    });

    test('stops downward movement at the top of a floor', () {
      final result = AabbMovement.resolveVertical(
        left: 30,
        top: 40,
        width: 30,
        height: 30,
        delta: 80,
        obstacles: [floor],
      );
      expect(result, 70);
    });

    test('allows movement when the other axis does not overlap', () {
      final result = AabbMovement.resolveHorizontal(
        left: 20,
        top: 140,
        width: 30,
        height: 20,
        delta: 100,
        obstacles: [wall],
      );
      expect(result, 120);
    });
  });

  test('cliff seam blocks descent and ascent but leaves stairs open', () {
    final terrain = ElevationGrid(width: 5, height: 3);
    terrain.addLayer(
      [
        [0, 1, 1, 1, 0],
        [0, 0, 29, 0, 0],
        [0, 0, 0, 0, 0],
      ],
      firstGid: 1,
      level: 1,
    );
    final walls = [
      for (final w in terrain.walls(tileSize: 64))
        Rect.fromLTWH(w.x, w.y, w.width, w.height),
    ];
    double move(double x, double y, double delta) =>
        AabbMovement.resolveVertical(
          left: x,
          top: y,
          width: 20,
          height: 20,
          delta: delta,
          obstacles: walls,
        );
    expect(move(80, 20, 100), 43.5); // high -> low: stop above the seam at 63.5
    expect(move(80, 100, -100), 64.5); // low -> high: stop below the same seam
    expect(move(144, 20, 100), 120); // stair corridor remains open
    expect(move(144, 100, -100), 0);
  });

  test(
    'CollisionGrid returns nearby colliders once and excludes distant ones',
    () {
      final grid = CollisionGrid(cellSize: 64);
      final nearby = CollisionComponent(
        position: Vector2(60, 20),
        size: Vector2(20, 20),
      );
      final distant = CollisionComponent(
        position: Vector2(512, 512),
        size: Vector2(64, 64),
      );
      grid.add(nearby);
      grid.add(distant);

      final candidates = grid.query(const Rect.fromLTWH(64, 24, 16, 16));
      expect(candidates, {nearby});
    },
  );
}

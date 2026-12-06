import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:gunwave/views/rpg_ui/island/island_navigation.dart';

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final nav = IslandNavigation.fromJson(
    jsonDecode(
      File('assets/data/campaign/home_island_navigation.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>,
  );
  require(nav.nodes.isNotEmpty, 'No safe ground');
  for (var i = 0; i < nav.nodes.length; i++) {
    final node = nav.nodes[i];
    for (final j in node.neighbors) {
      require(j >= 0 && j < nav.nodes.length, 'Invalid graph edge');
      final other = nav.nodes[j];
      require(other.neighbors.contains(i), 'One-way wandering route');
      require(
        (node.x - other.x).abs() + (node.y - other.y).abs() == 64,
        'Route skips a ground tile',
      );
    }
  }
  var walking = 0;
  var idle = 0;
  for (var seed = 0; seed < 16; seed++) {
    final walker = IslandWander(
      nav,
      seed: seed,
      spawnIndex: seed * nav.nodes.length ~/ 16,
    );
    final visited = <int>{walker.nodeIndex};
    final spawnX = walker.x;
    final spawnY = walker.y;
    for (var frame = 0; frame < 10000; frame++) {
      final beforeX = walker.x;
      final beforeY = walker.y;
      walker.update(1 / 60);
      if (frame < 300) visited.add(walker.nodeIndex);
      if (frame == 119) {
        require(
          sqrt(pow(walker.x - spawnX, 2) + pow(walker.y - spawnY, 2)) > 64,
          'Hero looks stationary during its first two seconds',
        );
      }
      if (walker.moving) {
        walking++;
      } else {
        idle++;
      }
      require(
        sqrt(pow(walker.x - beforeX, 2) + pow(walker.y - beforeY, 2)) <=
            IslandWander.speed / 60 + 0.00001,
        'Frame teleports',
      );
      final start = nav.nodes[walker.nodeIndex];
      final onGround =
          (walker.x == start.x && walker.y == start.y) ||
          start.neighbors.any((j) {
            final end = nav.nodes[j];
            const epsilon = 0.00001;
            return walker.x >= min(start.x, end.x) - epsilon &&
                walker.x <= max(start.x, end.x) + epsilon &&
                walker.y >= min(start.y, end.y) - epsilon &&
                walker.y <= max(start.y, end.y) + epsilon &&
                ((start.x == end.x && (walker.x - start.x).abs() < epsilon) ||
                    (start.y == end.y && (walker.y - start.y).abs() < epsilon));
          });
      require(onGround, 'Hero left the safe route');
    }
    require(visited.length >= 4, 'Hero bounced near one spawn point');
    final x = walker.x;
    final y = walker.y;
    walker.update(double.nan);
    walker.update(-1);
    require(walker.x == x && walker.y == y, 'Invalid dt changed position');
  }
  require(walking > 0 && idle > 0, 'Missing walking or idle behavior');
  stdout.writeln(
    'PASS: ${nav.nodes.length} route nodes; 160,000 safe movement frames '
    'across 16 heroes, with visible startup movement, multi-tile trips, idle/walk transitions and invalid-dt checks.',
  );
}

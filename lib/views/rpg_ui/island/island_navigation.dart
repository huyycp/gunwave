import 'dart:collection';
import 'dart:math';

/// Ground graph exported from the same Tiled map as the Home background.
class IslandNavigation {
  IslandNavigation(this.nodes, this.bounds);
  factory IslandNavigation.fromJson(Map<String, dynamic> json) =>
      IslandNavigation(
        [
          for (final raw in json['nodes'] as List)
            IslandNode(
              (raw['x'] as num).toDouble(),
              (raw['y'] as num).toDouble(),
              List<int>.from(raw['neighbors'] as List),
            ),
        ],
        List<double>.from(
          (json['bounds'] as List).map((v) => (v as num).toDouble()),
        ),
      );
  final List<IslandNode> nodes;
  final List<double> bounds;
}

class IslandNode {
  const IslandNode(this.x, this.y, this.neighbors);
  final double x;
  final double y;
  final List<int> neighbors;
}

/// Decorative walking follows full routes instead of bouncing between neighbors.
class IslandWander {
  IslandWander(this.navigation, {required int seed, required int spawnIndex})
    : _random = Random(seed),
      nodeIndex = spawnIndex % navigation.nodes.length {
    final node = navigation.nodes[nodeIndex];
    x = node.x;
    y = node.y;
  }

  // One and a half 64px terrain tiles per second makes motion visible at
  // Home's map scale. Pause only after reaching a destination several tiles away.
  static const speed = 96.0;
  static const minimumTripDistance = 192.0;
  static const minIdleSeconds = 0.4;
  static const maxIdleSeconds = 1.2;
  final IslandNavigation navigation;
  final Random _random;
  final Queue<int> _route = Queue<int>();
  int nodeIndex;
  int? _targetIndex;
  double _idleRemaining = 0;
  late double x;
  late double y;
  bool moving = false;
  bool facingLeft = false;

  void _planTrip() {
    final start = navigation.nodes[nodeIndex];
    final candidates = <int>[];
    for (var i = 0; i < navigation.nodes.length; i++) {
      final n = navigation.nodes[i];
      if ((n.x - start.x).abs() + (n.y - start.y).abs() >=
          minimumTripDistance) {
        candidates.add(i);
      }
    }
    if (candidates.isEmpty) {
      candidates.addAll(start.neighbors);
    }
    if (candidates.isEmpty) return;
    final goal = candidates[_random.nextInt(candidates.length)];
    final previous = List<int>.filled(navigation.nodes.length, -1);
    previous[nodeIndex] = nodeIndex;
    final search = Queue<int>()..add(nodeIndex);
    while (search.isNotEmpty && previous[goal] < 0) {
      final current = search.removeFirst();
      for (final neighbor in navigation.nodes[current].neighbors) {
        if (previous[neighbor] >= 0) continue;
        previous[neighbor] = current;
        search.add(neighbor);
      }
    }
    if (previous[goal] < 0) return;
    final reversed = <int>[];
    for (var i = goal; i != nodeIndex; i = previous[i]) {
      reversed.add(i);
    }
    _route.addAll(reversed.reversed);
  }

  void update(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    dt = min(dt, 0.1);
    if (_idleRemaining > 0) {
      _idleRemaining = max(0, _idleRemaining - dt);
      moving = false;
      return;
    }
    if (_targetIndex == null) {
      if (_route.isEmpty) _planTrip();
      if (_route.isEmpty) return;
      _targetIndex = _route.removeFirst();
    }
    final target = navigation.nodes[_targetIndex!];
    final dx = target.x - x;
    final dy = target.y - y;
    final distance = sqrt(dx * dx + dy * dy);
    final step = speed * dt;
    moving = distance > 0;
    if (dx != 0) facingLeft = dx < 0;
    if (distance <= step) {
      x = target.x;
      y = target.y;
      nodeIndex = _targetIndex!;
      _targetIndex = null;
      if (_route.isEmpty) {
        moving = false;
        _idleRemaining =
            minIdleSeconds +
            _random.nextDouble() * (maxIdleSeconds - minIdleSeconds);
      }
    } else {
      x += dx / distance * step;
      y += dy / distance * step;
    }
  }
}

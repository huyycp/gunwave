import 'dart:ui';

import 'package:flame/components.dart';
import 'package:gunwave/data/constants/game/game_color.dart';
import 'package:gunwave/data/constants/game/round_route_style.dart';

/// Pixel-stepped trail behind the playable round landmarks.
class RoundRouteComponent extends PositionComponent {
  RoundRouteComponent() : super(priority: 0);
  List<Vector2> points = [];
  double roadScale = 1;
  final _paint = Paint()..isAntiAlias = false;

  @override
  void render(Canvas canvas) {
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final mid = ((a.x + b.x) / 2).roundToDouble();
      for (final (width, color) in [
        (
          (RoundRouteStyle.roadWidth + RoundRouteStyle.roadBorderExtra) *
              roadScale,
          GameColors.roundRouteBorder,
        ),
        (RoundRouteStyle.roadWidth * roadScale, GameColors.roundRouteRoad),
      ]) {
        _paint.color = color;
        canvas.drawRect(
          Rect.fromLTRB(a.x, a.y - width / 2, mid, a.y + width / 2),
          _paint,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            mid - width / 2,
            a.y < b.y ? a.y : b.y,
            mid + width / 2,
            a.y > b.y ? a.y : b.y,
          ),
          _paint,
        );
        canvas.drawRect(
          Rect.fromLTRB(mid, b.y - width / 2, b.x, b.y + width / 2),
          _paint,
        );
      }
    }
  }
}

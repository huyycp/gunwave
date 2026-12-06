import 'dart:ui';

import 'package:flame/components.dart';
import 'package:gunwave/data/constants/game/game_color.dart';

/// Small pixel-drawn state mark so locked and cleared rounds read without tint.
class RoundStateIconComponent extends PositionComponent {
  RoundStateIconComponent({super.size, super.position, super.priority});

  bool isLocked = false;
  bool isCleared = false;

  final Paint _paint = Paint()..isAntiAlias = false;

  @override
  void render(Canvas canvas) {
    if (!isLocked && !isCleared) return;
    super.render(canvas);

    final scale = size.x / 16;
    _paint.color = GameColors.roundStateBadge;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _paint);
    _paint.color = isCleared ? GameColors.roundCleared : GameColors.roundLocked;

    if (isCleared) {
      _pixel(canvas, scale, 3, 8, 3, 2);
      _pixel(canvas, scale, 6, 10, 3, 2);
      _pixel(canvas, scale, 9, 6, 3, 4);
      _pixel(canvas, scale, 12, 3, 2, 3);
      return;
    }

    _pixel(canvas, scale, 4, 3, 8, 2);
    _pixel(canvas, scale, 4, 5, 2, 3);
    _pixel(canvas, scale, 10, 5, 2, 3);
    _pixel(canvas, scale, 3, 8, 10, 6);
    _paint.color = GameColors.roundStateBadge;
    _pixel(canvas, scale, 7, 10, 2, 2);
  }

  void _pixel(
    Canvas canvas,
    double scale,
    int x,
    int y,
    int width,
    int height,
  ) {
    canvas.drawRect(
      Rect.fromLTWH(x * scale, y * scale, width * scale, height * scale),
      _paint,
    );
  }
}

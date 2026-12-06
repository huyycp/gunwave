import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/views/game/components/sub_components/pixel_health_bar_painter.dart';

/// Compact monster HP kept upright when the sprite flips.
class HealthBar extends PositionComponent {
  HealthBar({
    required this.maxHealth,
    required int currentHealth,
    required this.width,
    super.position,
  }) : currentHealth = currentHealth.clamp(0, maxHealth > 0 ? maxHealth : 0),
       super(size: Vector2(width, barHeight), anchor: Anchor.bottomCenter);

  static const barHeight = GameHudStyle.healthWorldHeight;
  @override
  final double width;
  final int maxHealth;
  int currentHealth;

  /// Current fill ratio after the configured HP bounds have been applied.
  double get healthRatio => maxHealth > 0
      ? PixelHealthBarPainter.normalizedRatio(currentHealth / maxHealth)
      : 0;
  String get label => '$currentHealth / $maxHealth';

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (parent is PositionComponent &&
        (parent! as PositionComponent).scale.x < 0) {
      canvas.translate(width, 0);
      canvas.scale(-1, 1);
    }
    PixelHealthBarPainter.draw(
      canvas,
      Rect.fromLTWH(0, 0, width, height),
      healthRatio,
    );
    canvas.restore();
    super.render(canvas);
  }

  void updateHealth(int newHealth) {
    currentHealth = newHealth.clamp(0, maxHealth > 0 ? maxHealth : 0);
  }
}

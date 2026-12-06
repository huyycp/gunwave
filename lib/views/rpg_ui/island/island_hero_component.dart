import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:gunwave/data/constants/game/game_color.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/views/rpg_ui/island/island_navigation.dart';

/// A tappable owned hero whose feet follow safe map-space waypoints.
class IslandHeroComponent extends PositionComponent with TapCallbacks {
  IslandHeroComponent({
    required this.heroIndex,
    required this.wander,
    required this.idle,
    required this.run,
    required this.onSelected,
    required this.selected,
  }) : super(anchor: Anchor.bottomCenter) {
    _sprite = SpriteAnimationComponent(
      animation: idle,
      anchor: Anchor.center,
      position: Vector2.zero(),
    );
    add(_sprite);
  }

  final int heroIndex;
  final IslandWander wander;
  final void Function(int) onSelected;
  final SpriteAnimation idle;
  final SpriteAnimation run;
  late final SpriteAnimationComponent _sprite;
  bool selected;
  bool _wasMoving = false;
  double worldScale = 1;

  @override
  void update(double dt) {
    wander.update(dt);
    position.setValues(wander.x, wander.y);
    // Characters lower on the island render in front of those further away.
    priority = wander.y.round();
    if (_wasMoving != wander.moving) {
      _sprite.animation = wander.moving ? run : idle;
      _wasMoving = wander.moving;
    }
    _sprite.scale.x = wander.facingLeft ? -1 : 1;
    super.update(dt);
  }

  void resizeForScreen(double scale) {
    worldScale = scale;
    // Visual size follows terrain zoom. Only the invisible tap target remains
    // fixed in screen pixels, so heroes cannot dwarf a smaller island.
    const frame =
        GameMenuStyle.spriteFrameSize * GameMenuStyle.islandHeroWorldScale;
    final target = GameMenuStyle.islandHeroTouchSize / scale;
    size = Vector2(target, target);
    _sprite
      ..size = Vector2.all(frame)
      ..position = Vector2(target / 2, target - frame * 0.17);
  }

  @override
  void onTapUp(TapUpEvent event) => onSelected(heroIndex);

  @override
  void render(Canvas canvas) {
    // The selection ring follows the body, not the larger invisible tap target.
    final radiusX = _sprite.width * 0.14;
    final center = Offset(size.x / 2, size.y);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: radiusX * 2,
        height: radiusX * 0.55,
      ),
      Paint()
        ..color = selected
            ? GameColors.uiText.withValues(alpha: 0.35)
            : GameColors.uiTextShadow.withValues(alpha: 0.2),
    );
    if (selected) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: radiusX * 2,
          height: radiusX * 0.55,
        ),
        Paint()
          ..color = GameColors.uiText
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 / worldScale,
      );
    }
    super.render(canvas);
  }
}

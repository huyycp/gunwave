import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';
import 'package:gunwave/views/game/combat/status_effect.dart';
import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';

/// Player-only status icons with real simulation-time seconds or charges.
class StatusEffectStripComponent extends PositionComponent with TapCallbacks {
  StatusEffectStripComponent(this.font);
  static const cellWidth = 48.0;
  static const iconSize = 32.0;
  static const cellHeight = 56.0;
  static const iconTimerGap = 4.0;
  final SpriteFontRenderer font;
  final Paint _borderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameHudStyle.statusBorderWidth
    ..isAntiAlias = false;
  List<ActiveStatusEffect> effects = const [];
  List<ActiveStatusEffect> _renderedEffects = const [];
  final List<TextComponent> _timers = [];
  int _renderedCount = -1;
  int _renderedPage = -1;
  int _renderedTotal = -1;
  int _page = 0;
  int _visibleSlots = 0;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    for (var i = 0; i < _visibleSlots; i++) {
      final effect = effects[_startIndex() + i];
      _borderPaint.color = effect.isDebuff
          ? GameHudStyle.statusDebuffBorder
          : GameHudStyle.statusBuffBorder;
      canvas.drawRect(
        Rect.fromLTWH(
          i * cellWidth + (cellWidth - iconSize) / 2 - 1,
          0,
          iconSize + 2,
          iconSize + 2,
        ),
        _borderPaint,
      );
    }
  }

  int _startIndex() {
    final count = visibleCount;
    if (count == 0 || effects.length <= count) return 0;
    final capacity = math.max(1, count - 1);
    return _page * capacity;
  }

  @override
  void onTapUp(TapUpEvent event) {
    final capacity = math.max(1, visibleCount - 1);
    if (effects.length <= visibleCount) return;
    _page = (_page + 1) % (effects.length / capacity).ceil();
    setEffects(effects);
  }

  int get visibleCount => math.max(0, (width / cellWidth).floor());
  void setEffects(List<ActiveStatusEffect> value) {
    effects = value;
    final count = visibleCount;
    final overflow = value.length > count;
    final capacity = math.max(1, count - 1);
    if (!overflow) _page = 0;
    _page = _page.clamp(0, math.max(0, (value.length / capacity).ceil() - 1));
    if (identical(value, _renderedEffects) &&
        count == _renderedCount &&
        _page == _renderedPage) {
      return;
    }
    final start = overflow ? _page * capacity : 0;
    final slots = count == 0
        ? 0
        : overflow
        ? math.min(capacity, value.length - start)
        : value.length;
    final sameLayout =
        count == _renderedCount &&
        _page == _renderedPage &&
        value.length == _renderedTotal &&
        slots == _visibleSlots &&
        List.generate(slots, (i) => i).every(
          (i) =>
              value[start + i].key == _renderedEffects[start + i].key &&
              value[start + i].isDebuff == _renderedEffects[start + i].isDebuff,
        );
    _renderedEffects = value;
    _renderedCount = count;
    _renderedPage = _page;
    _renderedTotal = value.length;
    if (sameLayout) {
      for (var i = 0; i < slots; i++) {
        final text = _timerText(value[start + i]);
        if (_timers[i].text != text) _timers[i].text = text;
      }
      return;
    }
    removeAll(children.toList());
    _timers.clear();
    _visibleSlots = slots;
    for (var i = 0; i < slots; i++) {
      final effect = value[start + i];
      final badge = AbilityBadgeComponent(
        style: AbilityVisualStyle.forKey(effect.key),
        size: Vector2.all(iconSize),
        position: Vector2(i * cellWidth + cellWidth / 2, iconSize / 2),
      );
      badge.setState(enabled: true, active: true, cooldownProgress: 0);
      add(badge);
      if (effect.isDebuff) {
        add(
          TextComponent(
            text: '-',
            textRenderer: font,
            position: Vector2(i * cellWidth + 2, 0),
          ),
        );
      }
      final timer = TextComponent(
        text: _timerText(effect),
        textRenderer: font,
        anchor: Anchor.topCenter,
        position: Vector2(
          i * cellWidth + cellWidth / 2,
          iconSize + iconTimerGap,
        ),
      );
      _timers.add(timer);
      add(timer);
    }
    if (overflow && count > 1) {
      add(
        TextComponent(
          text: '+${value.length - slots}',
          textRenderer: font,
          anchor: Anchor.center,
          position: Vector2((count - .5) * cellWidth, iconSize),
        ),
      );
    }
  }

  String _timerText(ActiveStatusEffect effect) => effect.remaining != null
      ? '${effect.remaining!.ceil()}s'
      : '${effect.charges ?? ''}';
}

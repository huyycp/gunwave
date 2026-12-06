import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';

/// Draws a compact pixel glyph and state overlay for a combat ability.
class AbilityBadgeComponent extends PositionComponent {
  AbilityBadgeComponent({
    required this.style,
    required Vector2 size,
    Vector2? position,
    Anchor anchor = Anchor.center,
  }) : super(size: size, position: position, anchor: anchor);

  static const _glyphs = <String, List<String>>{
    'bulwark': [
      '0000001111000000',
      '0000001111000000',
      '0011111111111100',
      '0011111111111100',
      '0011110000111100',
      '0011110000111100',
      '0011110000111100',
      '0011110000111100',
      '0000111111110000',
      '0000111111110000',
      '0000111111110000',
      '0000111111110000',
      '0000001111000000',
      '0000001111000000',
      '0000000000000000',
      '0000000000000000',
    ],
    'power_break': [
      '0000110000000000',
      '0000110000000000',
      '0011110011001100',
      '0011110011001100',
      '0011111111111100',
      '0011111111111100',
      '0000111111111100',
      '0000111111111100',
      '0000111111111100',
      '0000111111111100',
      '0000001111110000',
      '0000001111110000',
      '0000001111000000',
      '0000001111000000',
      '0000000000000000',
      '0000000000000000',
    ],
    'thunder_crash': [
      '0000000011110000',
      '0000000011110000',
      '0000001111000000',
      '0000001111000000',
      '0000111100000000',
      '0000111100000000',
      '0011111111111100',
      '0011111111111100',
      '0000000011110000',
      '0000000011110000',
      '0000001111000000',
      '0000001111000000',
      '0000111100000000',
      '0000111100000000',
      '0000110000000000',
      '0000110000000000',
    ],
    'rift_slash': [
      '0000000000001111',
      '0000000000001111',
      '0000000000111100',
      '0000000000111100',
      '0000001111110000',
      '0000001111110000',
      '0000111111000000',
      '0000111111000000',
      '0011111100000000',
      '0011111100000000',
      '1111110000000000',
      '1111110000000000',
      '1111000000000000',
      '1111000000000000',
      '1100000000000000',
      '1100000000000000',
    ],
    'first_aid': [
      '0000001111000000',
      '0000001111000000',
      '0000001111000000',
      '0000001111000000',
      '0011111111111100',
      '0011111111111100',
      '1111111111111111',
      '1111111111111111',
      '1111111111111111',
      '1111111111111111',
      '0011111111111100',
      '0011111111111100',
      '0000001111000000',
      '0000001111000000',
      '0000001111000000',
      '0000001111000000',
    ],
    'flame_brand': [
      '0000001100000000',
      '0000001100000000',
      '0000001111000000',
      '0000001111000000',
      '0000111111110000',
      '0000111111110000',
      '0011111100111100',
      '0011111100111100',
      '0011111111111100',
      '0011111111111100',
      '0011110011111100',
      '0011110011111100',
      '0000111111110000',
      '0000111111110000',
      '0000001111000000',
      '0000001111000000',
    ],
    'quickstep': [
      '0000000011110000',
      '0000000011110000',
      '0000111111111100',
      '0000111111111100',
      '0000001111000000',
      '0000001111000000',
      '0000111111110000',
      '0000111111110000',
      '0011110000111100',
      '0011110000111100',
      '1111000000001111',
      '1111000000001111',
      '0000111100000000',
      '0000111100000000',
      '0011110000000000',
      '0011110000000000',
    ],
    'hex_seal': [
      '0000001111000000',
      '0000001111000000',
      '0000111111110000',
      '0000111111110000',
      '0011110000111100',
      '0011110000111100',
      '1111001111001111',
      '1111001111001111',
      '1111001111001111',
      '1111001111001111',
      '0011110000111100',
      '0011110000111100',
      '0000111111110000',
      '0000111111110000',
      '0000001111000000',
      '0000001111000000',
    ],
  };

  AbilityVisualStyle? style;
  final Paint _paint = Paint()..isAntiAlias = false;
  bool _isEnabled = true;
  bool _isActive = false;
  double _cooldownProgress = 0;
  double _pulseRemaining = 0;

  bool get isEnabled => _isEnabled;
  bool get isActive => _isActive;
  double get cooldownProgress => _cooldownProgress;
  bool get isPulsing => _pulseRemaining > 0;

  /// Applies the current ability state without owning gameplay rules.
  void setState({
    required bool enabled,
    required bool active,
    required double cooldownProgress,
  }) {
    _isEnabled = enabled;
    _isActive = active;
    _cooldownProgress = cooldownProgress.isFinite
        ? cooldownProgress.clamp(0.0, 1.0).toDouble()
        : 0;
  }

  /// Starts a short ready pulse for the transition back to an actionable state.
  void pulse() => _pulseRemaining = GameHudStyle.abilityReadyPulseDuration;

  @override
  void update(double dt) {
    super.update(dt);
    if (!dt.isFinite || dt <= 0) return;
    _pulseRemaining = math.max(0, _pulseRemaining - dt).toDouble();
  }

  @override
  void render(Canvas canvas) {
    final cell = math.max(1.0, (math.min(width, height) / 16).floorToDouble());
    final glyph = _glyphs[style?.key] ?? const ['00100', '01110', '11111'];
    final glyphWidth = glyph.first.length * cell;
    final glyphHeight = glyph.length * cell;
    final left = (width - glyphWidth) / 2;
    final top = (height - glyphHeight) / 2;

    for (var row = 0; row < glyph.length; row++) {
      for (var column = 0; column < glyph[row].length; column++) {
        if (glyph[row][column] != '1') continue;
        _drawCell(
          canvas,
          left + column * cell,
          top + row * cell,
          cell,
          GameHudStyle.abilityGlyphOutline,
        );
        _drawCell(
          canvas,
          left + column * cell,
          top + row * cell,
          cell,
          style?.color ?? GameHudStyle.abilityReadyPulse,
          inset: math.min(1, cell / 3),
        );
      }
    }

    if (_cooldownProgress > 0) {
      _paint.color = GameHudStyle.abilityCooldownOverlay;
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          height * (1 - _cooldownProgress),
          width,
          height * _cooldownProgress,
        ),
        _paint,
      );
    }

    if (_isActive) {
      _paint
        ..color = (style?.color ?? GameHudStyle.abilityReadyPulse).withValues(
          alpha: .9,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell / 2);
      canvas.drawRect(
        Rect.fromLTWH(cell / 2, cell / 2, width - cell, height - cell),
        _paint,
      );
      _paint.style = PaintingStyle.fill;
    }

    if (isPulsing) {
      final alpha = (_pulseRemaining / GameHudStyle.abilityReadyPulseDuration)
          .clamp(0.0, 1.0);
      _paint.color = GameHudStyle.abilityReadyPulse.withValues(alpha: alpha);
      canvas.drawRect(Rect.fromLTWH(0, 0, width, cell), _paint);
      canvas.drawRect(Rect.fromLTWH(0, height - cell, width, cell), _paint);
    }
  }

  void _drawCell(
    Canvas canvas,
    double x,
    double y,
    double cell,
    Color color, {
    double inset = 0,
  }) {
    _paint.color = color.withValues(alpha: _isEnabled ? 1 : .55);
    _paint.style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        x + inset,
        y + inset,
        math.max(1, cell - inset * 2),
        math.max(1, cell - inset * 2),
      ),
      _paint,
    );
  }
}

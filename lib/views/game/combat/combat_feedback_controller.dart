import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/views/game/combat/combatant.dart';
import 'package:gunwave/views/game/components/hit_impact.dart';
import 'package:gunwave/views/game/components/damage_number.dart';

/// Shared render-only hit highlight and directional recoil for combatants.
class CombatHitReaction {
  double _remaining = 0;
  double _localSign = -1;

  bool get isActive => _remaining > 0;

  void trigger({
    required Vector2? origin,
    required Vector2 targetCenter,
    required double scaleX,
  }) {
    _remaining = GameHudStyle.damageReactionDuration;
    final worldSign = origin == null || origin.x == targetCenter.x
        ? (scaleX < 0 ? 1.0 : -1.0)
        : (targetCenter.x >= origin.x ? 1.0 : -1.0);
    _localSign = scaleX < 0 ? -worldSign : worldSign;
  }

  void update(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    _remaining = math.max(0, _remaining - dt);
  }

  void render(
    Canvas canvas,
    Paint paint, {
    required bool reduceMotion,
    required void Function() drawBody,
  }) {
    if (_remaining <= 0) {
      drawBody();
      return;
    }
    canvas.save();
    if (!reduceMotion) {
      canvas.translate(
        _localSign *
            GameHudStyle.damageRecoilPixels *
            (_remaining / GameHudStyle.damageReactionDuration),
        0,
      );
    }
    final previousFilter = paint.colorFilter;
    paint.colorFilter = const ColorFilter.mode(
      GameHudStyle.hitHighlight,
      BlendMode.srcATop,
    );
    drawBody();
    paint.colorFilter = previousFilter;
    canvas.restore();
  }
}

/// Optional game-level presentation sink; plain Flame test worlds still render hits.
abstract interface class CombatFeedbackHost {
  bool get reduceMotion;
  void onCombatImpact(CombatImpact impact);
}

class CombatImpact {
  CombatImpact({
    required this.damage,
    required this.amount,
    required Vector2 position,
    required this.player,
    required this.lethal,
  }) : position = position.clone();
  final Damage damage;
  final int amount;
  final Vector2 position;
  final bool player;
  final bool lethal;
  bool get periodic => damage.source == DamageSource.fire;
  bool get heavy => damage.source == DamageSource.ability;

  static void show(
    Component? world,
    CombatImpact impact, {
    required double width,
    required double height,
  }) {
    final game = world?.findGame();
    final CombatFeedbackHost? feedbackHost = game is CombatFeedbackHost
        ? game as CombatFeedbackHost
        : null;
    DamageNumber.show(
      world,
      impact.position,
      impact.amount,
      player: impact.player,
    );
    HitImpact.show(
      world,
      impact.position,
      width: width,
      height: height,
      direction: impact.damage.origin == null
          ? null
          : impact.position - impact.damage.origin!,
      heavy: impact.heavy,
      player: impact.player,
      periodic: impact.periodic,
      lethal: impact.lethal,
      reduceMotion: feedbackHost?.reduceMotion ?? false,
    );
    feedbackHost?.onCombatImpact(impact);
  }
}

/// Bounded pauses/shake use elapsed presentation time, independent of combat time.
class CombatFeedbackController {
  static const hapticInterval = .120;
  static const shakeDuration = .120;
  static const shakeAmplitude = 2.0;
  // Different angular frequencies avoid a visibly repeated diagonal wobble.
  static const shakeFrequencyX = 113.0;
  static const shakeFrequencyY = 157.0;
  static const normalPause = .033;
  static const heavyPause = .067;
  static const hurtPause = .050;
  static const pauseWindow = .250;
  static const maxPausePerWindow = .100;
  bool hitPauseEnabled = true;
  double shakeScale = 1;
  double stopRemaining = 0;
  double _time = 0;
  double _shakeRemaining = 0;
  double _shakeAmplitude = 0;
  final List<(double, double)> _pauses = [];
  final Map<Object, double> _groups = {};
  void Function(CombatImpact)? onCue;

  void update(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    _time += dt;
    _shakeRemaining = math.max(0, _shakeRemaining - dt);
    _groups.removeWhere((_, time) => _time - time > pauseWindow);
    _pauses.removeWhere((p) => _time - p.$1 > pauseWindow);
  }

  bool accept(CombatImpact impact) {
    if (impact.periodic) return false;
    final group = impact.damage.group;
    if (group != null && _groups.containsKey(group)) return false;
    if (group != null) _groups[group] = _time;
    onCue?.call(impact);
    final requested = impact.player
        ? hurtPause
        : impact.heavy
        ? heavyPause
        : normalPause;
    final used = _pauses.fold(0.0, (sum, p) => sum + p.$2);
    final allowed = math.min(
      requested,
      math.max(0.0, maxPausePerWindow - used),
    );
    if (hitPauseEnabled && allowed > stopRemaining) {
      final added = allowed - stopRemaining;
      stopRemaining = allowed;
      _pauses.add((_time, added));
    }
    if (impact.player || impact.heavy) {
      _shakeRemaining = shakeDuration;
      _shakeAmplitude = shakeAmplitude;
    }
    return true;
  }

  /// Returns the portion of elapsed time that may advance simulation.
  double consumeFreeze(double dt) {
    if (!hitPauseEnabled) stopRemaining = 0;
    final frozen = math.min(stopRemaining, dt);
    stopRemaining -= frozen;
    return dt - frozen;
  }

  Vector2 get shakeOffset {
    final amplitude =
        _shakeAmplitude * shakeScale * (_shakeRemaining / shakeDuration);
    return Vector2(
      (math.sin(_time * shakeFrequencyX) * amplitude).roundToDouble(),
      (math.cos(_time * shakeFrequencyY) * amplitude).roundToDouble(),
    );
  }

  void reset() {
    stopRemaining = 0;
    _shakeRemaining = 0;
    _groups.clear();
    _pauses.clear();
  }
}

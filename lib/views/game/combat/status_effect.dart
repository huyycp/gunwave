/// Immutable view of one actor's live modifier for presentation.
class ActiveStatusEffect {
  const ActiveStatusEffect({
    required this.key,
    this.remaining,
    this.charges,
    required this.isDebuff,
  });
  final String key;
  final double? remaining;
  final int? charges;
  final bool isDebuff;
}

/// A temporary combat modifier; adding the same key refreshes its state.
class StatusEffect {
  StatusEffect({
    required this.key,
    this.duration,
    this.damageReduction = 0,
    this.damageMultiplier = 1,
    this.moveSpeedMultiplier = 1,
    this.attackSpeedMultiplier = 1,
    this.stunned = false,
    this.invulnerable = false,
    this.charges,
  });

  final String key;
  double? duration;
  final double damageReduction;
  final double damageMultiplier;
  final double moveSpeedMultiplier;
  final double attackSpeedMultiplier;
  final bool stunned;
  final bool invulnerable;
  int? charges;

  bool get expired => (duration != null && duration! <= 0) || charges == 0;
}

/// Combines live modifiers without changing an actor's permanent attributes.
class StatusEffectController {
  final Map<String, StatusEffect> _effects = {};

  List<ActiveStatusEffect> get activeEffects => List.unmodifiable(
    [
      for (final e in _effects.values.where((e) => !e.expired))
        ActiveStatusEffect(
          key: e.key,
          remaining: e.duration,
          charges: e.charges,
          isDebuff: _isDebuff(e),
        ),
    ]..sort((a, b) => a.key.compareTo(b.key)),
  );

  List<ActiveStatusEffect> _displayEffects = const [];

  /// Cached presentation values, refreshed only when a visible second,
  /// charge count, or effect identity changes.
  List<ActiveStatusEffect> get displayEffects {
    var liveCount = 0;
    for (final effect in _effects.values) {
      if (!effect.expired) liveCount++;
    }
    if (liveCount == _displayEffects.length &&
        _displayEffects.every((view) {
          final effect = _effects[view.key];
          return effect != null &&
              !effect.expired &&
              effect.duration?.ceil() == view.remaining?.ceil() &&
              effect.charges == view.charges &&
              _isDebuff(effect) == view.isDebuff;
        })) {
      return _displayEffects;
    }
    _displayEffects = activeEffects;
    return _displayEffects;
  }

  bool _isDebuff(StatusEffect effect) =>
      effect.stunned ||
      effect.damageMultiplier < 1 ||
      effect.moveSpeedMultiplier < 1 ||
      effect.attackSpeedMultiplier < 1;

  bool get isStunned => _effects.values.any((e) => e.stunned);
  bool get isInvulnerable => _effects.values.any((e) => e.invulnerable);
  double get moveSpeedMultiplier =>
      _effects.values.fold(1, (value, e) => value * e.moveSpeedMultiplier);
  double get attackSpeedMultiplier =>
      _effects.values.fold(1, (value, e) => value * e.attackSpeedMultiplier);

  /// Refreshes the effect with the same key instead of stacking it.
  void add(StatusEffect effect) => _effects[effect.key] = effect;

  StatusEffect? operator [](String key) => _effects[key];

  void remove(String key) => _effects.remove(key);

  /// Resolves mitigation for both fire and ordinary combat damage.
  int incomingDamage(int amount) {
    if (amount <= 0 || isInvulnerable) return 0;
    final multiplier = _effects.values.fold<double>(
      1,
      (value, e) => value * (1 - e.damageReduction.clamp(0, 1)),
    );
    return (amount * multiplier).round();
  }

  /// Consumes one charge per attack swing, irrespective of targets hit.
  double consumeAttackMultiplier() {
    var multiplier = 1.0;
    for (final effect in _effects.values) {
      multiplier *= effect.damageMultiplier;
      if (effect.charges != null) effect.charges = effect.charges! - 1;
    }
    _effects.removeWhere((_, effect) => effect.expired);
    return multiplier;
  }

  /// Advances duration using simulation time rather than wall-clock timers.
  void update(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    for (final effect in _effects.values) {
      if (effect.duration != null) effect.duration = effect.duration! - dt;
    }
    _effects.removeWhere((_, effect) => effect.expired);
  }

  void clear() => _effects.clear();
}

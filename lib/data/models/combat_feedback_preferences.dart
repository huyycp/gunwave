/// Device-local combat presentation choices. They never change damage rules.
class CombatFeedbackPreferences {
  const CombatFeedbackPreferences({
    this.shake = 1,
    this.hitPause = true,
    this.haptics = false,
    this.sfx = true,
  });
  final int shake; // 0 off, 1 low, 2 normal
  final bool hitPause;
  final bool haptics;
  final bool sfx;
}

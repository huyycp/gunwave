import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';
import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithFlameGame('ability badge exposes ready, active, and cooldown state', (
    game,
  ) async {
    final badge = AbilityBadgeComponent(
      style: AbilityVisualStyle.flameBrand,
      size: Vector2.all(28),
    );
    await game.ensureAdd(badge);

    badge.setState(enabled: false, active: false, cooldownProgress: .75);
    expect(badge.isEnabled, isFalse);
    expect(badge.cooldownProgress, .75);

    badge.setState(enabled: true, active: true, cooldownProgress: 0);
    expect(badge.isEnabled, isTrue);
    expect(badge.isActive, isTrue);
    expect(badge.cooldownProgress, 0);

    badge.pulse();
    badge.update(.1);
    expect(badge.isPulsing, isTrue);
  });

  testWithFlameGame('ability badge accepts a neutral style fallback', (
    game,
  ) async {
    final badge = AbilityBadgeComponent(style: null, size: Vector2.all(28));
    await game.ensureAdd(badge);

    badge.setState(enabled: true, active: false, cooldownProgress: 1.2);

    expect(badge.cooldownProgress, 1);
    expect(badge.isEnabled, isTrue);
  });
}

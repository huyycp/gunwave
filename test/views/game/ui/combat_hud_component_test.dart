import 'package:gunwave/views/game/combat/status_effect.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';
import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/components/asset_progress_bar_component.dart';
import 'package:gunwave/views/game/ui/components/combat_hud_component.dart';

import 'campaign_ui_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithFlameGame('HUD updates player health, effects, and ability state', (
    game,
  ) async {
    final labels = testCampaignUiLabels();
    var pauses = 0;
    var abilityActivations = 0;
    final hud = await CombatHudComponent.load(
      game.images,
      labels: labels,
      safeAreaInsets: EdgeInsets.zero,
      showAbility: true,
      showKeyboardGuide: false,
      abilityStyle: AbilityVisualStyle.thunderCrash,
      onPause: () => pauses++,
      onActivateAbility: () => abilityActivations++,
    );
    await game.ensureAdd(hud);

    hud.updateSnapshot(
      const CombatHudSnapshot(
        playerHealth: 70,
        playerMaxHealth: 100,
        abilityAvailable: false,
        abilityStatus: 'Ready in 3s',
        abilityCooldownSeconds: 3,
        abilityCharges: 2,
        playerEffects: [
          ActiveStatusEffect(key: 'bulwark', remaining: .1, isDebuff: false),
        ],
        abilityCooldownProgress: .75,
      ),
    );
    expect(hud.isHealthHitAccentActive, isFalse);
    hud.updateSnapshot(
      const CombatHudSnapshot(
        playerHealth: 60,
        playerMaxHealth: 100,
        abilityAvailable: false,
        abilityStatus: 'Ready in 3s',
        abilityCooldownSeconds: 3,
        abilityCharges: 2,
        playerEffects: [
          ActiveStatusEffect(key: 'bulwark', remaining: .1, isDebuff: false),
        ],
        abilityCooldownProgress: .75,
      ),
    );
    expect(hud.isHealthHitAccentActive, isTrue);
    hud.update(.2);
    expect(hud.isHealthHitAccentActive, isFalse);

    expect(hud.snapshot?.playerHealth, 60);
    final bars = hud.children.whereType<AssetProgressBarComponent>().toList();
    expect(bars, hasLength(1));
    expect(bars.first.value, 0.6);
    expect(hud.abilityCountdown.text, '3s');
    expect(hud.abilityCharges.text, 'x2');
    await game.ready();
    expect(
      hud.effectStrip.children.whereType<TextComponent>().map((t) => t.text),
      contains('1s'),
    );
    bars.first.update(.1);
    expect(bars.first.trailValue, greaterThan(.6));
    bars.first.update(.3);
    expect(bars.first.trailValue, .6);
    bars.first.value = .8;
    expect(bars.first.trailValue, .8);
    final panels = hud.children.whereType<AssetPanelComponent>().toList();
    expect(panels, hasLength(2));
    expect(panels.first.isVisible, isTrue);
    final buttons = hud.children.whereType<AssetButtonComponent>().toList();
    final ability = buttons.last;
    final badge = ability.children.whereType<AbilityBadgeComponent>().single;
    expect(badge.cooldownProgress, .75);
    expect(badge.isEnabled, isFalse);
    expect(ability.enabled, isFalse);
    expect(ability.selected, isFalse);

    hud.updateSnapshot(
      const CombatHudSnapshot(
        playerHealth: 60,
        playerMaxHealth: 100,
        abilityAvailable: true,
        abilityStatus: 'Active 2s',
        abilityCooldownProgress: 0,
        abilityActive: true,
        abilityStyle: AbilityVisualStyle.thunderCrash,
      ),
    );
    expect(badge.isEnabled, isTrue);
    expect(badge.isActive, isTrue);
    expect(badge.isPulsing, isTrue);
    expect(ability.enabled, isTrue);
    expect(ability.selected, isTrue);

    hud.showNotice('Gesture input unavailable');
    expect(panels.last.isVisible, isTrue);
    hud.update(4);
    expect(panels.last.isVisible, isFalse);

    final pause = buttons.first;
    pause.onTapDown(
      TapDownEvent(1, game, TapDownDetails(globalPosition: Offset.zero)),
    );
    pause.onTapUp(
      TapUpEvent(
        1,
        game,
        TapUpDetails(
          globalPosition: Offset.zero,
          kind: PointerDeviceKind.touch,
        ),
      ),
    );
    ability.enabled = true;
    ability.onTapDown(
      TapDownEvent(2, game, TapDownDetails(globalPosition: Offset.zero)),
    );
    ability.onTapUp(
      TapUpEvent(
        2,
        game,
        TapUpDetails(
          globalPosition: Offset.zero,
          kind: PointerDeviceKind.touch,
        ),
      ),
    );
    expect(pauses, 1);
    expect(abilityActivations, 1);
  });
}

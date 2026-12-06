import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';
import 'package:gunwave/views/game/combat/status_effect.dart';
import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/components/asset_progress_bar_component.dart';
import 'package:gunwave/views/game/ui/components/combat_hud_component.dart';

import 'campaign_ui_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithFlameGame('HUD respects safe insets and responsive screen widths', (
    game,
  ) async {
    final hud = await CombatHudComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: const EdgeInsets.fromLTRB(24, 12, 20, 14),
      showAbility: true,
      showKeyboardGuide: false,
      abilityStyle: AbilityVisualStyle.flameBrand,
      onPause: () {},
      onActivateAbility: () {},
    );
    await game.ensureAdd(hud);
    hud.updateSnapshot(
      const CombatHudSnapshot(
        playerHealth: 80,
        playerMaxHealth: 100,
        abilityAvailable: true,
        abilityStatus: 'Ready',
        playerEffects: [
          ActiveStatusEffect(key: 'bulwark', remaining: 8, isDebuff: false),
          ActiveStatusEffect(key: 'hex_seal', remaining: 2, isDebuff: true),
        ],
      ),
    );

    double? previousAbilityLabelScale;
    for (final size in [
      Vector2(360, 320),
      Vector2(640, 360),
      Vector2(1280, 720),
      Vector2(1920, 1080),
    ]) {
      hud.onGameResize(size);
      final healthPanel = hud.children.whereType<AssetPanelComponent>().first;
      final healthText = hud.children
          .whereType<TextComponent<SpriteFontRenderer>>()
          .first;
      final healthBar = hud.children
          .whereType<AssetProgressBarComponent>()
          .single;
      final abilityButton = hud.children.whereType<AssetButtonComponent>().last;
      final pauseButton = hud.children.whereType<AssetButtonComponent>().first;
      final hudTexts = hud.children
          .whereType<TextComponent<SpriteFontRenderer>>();
      final healthRect = healthPanel.toAbsoluteRect();
      final effectsRect = hud.effectStrip.toAbsoluteRect();
      final pauseRect = pauseButton.toAbsoluteRect();
      final abilityBadge = abilityButton.children
          .whereType<AbilityBadgeComponent>()
          .single;
      final abilityLabel = hud.abilityCountdown;
      expect(healthPanel.x, greaterThanOrEqualTo(24));
      expect(healthPanel.y, greaterThanOrEqualTo(12));
      expect(healthBar.x, greaterThanOrEqualTo(healthPanel.x));
      expect(healthBar.y, greaterThan(healthText.y));
      expect(
        healthBar.x + healthBar.width,
        lessThanOrEqualTo(healthPanel.x + healthPanel.width),
      );
      expect(
        healthBar.y + healthBar.height,
        lessThanOrEqualTo(healthPanel.y + healthPanel.height),
      );
      expect(
        healthPanel.x + healthPanel.width,
        lessThanOrEqualTo(pauseButton.x),
      );
      expect(healthRect.overlaps(pauseRect), isFalse);
      expect(
        hudTexts.any(
          (text) => text.text.contains('Stage') || text.text.contains('Round'),
        ),
        isFalse,
      );
      expect(hud.effectStrip.visibleCount, greaterThan(0));
      expect(effectsRect.overlaps(healthRect), isFalse);
      expect(effectsRect.overlaps(pauseRect), isFalse);
      expect(
        effectsRect.left >= healthRect.right ||
            effectsRect.top >= healthRect.bottom,
        isTrue,
      );
      expect(
        abilityButton.x + abilityButton.width,
        lessThanOrEqualTo(size.x - 20),
      );
      expect(
        abilityButton.containsLocalPoint(
          Vector2(abilityButton.width / 2, abilityButton.height / 2),
        ),
        isTrue,
      );
      expect(abilityBadge.x, greaterThanOrEqualTo(0));
      expect(abilityBadge.y, greaterThanOrEqualTo(0));
      expect(
        abilityBadge.x + abilityBadge.width / 2,
        lessThanOrEqualTo(abilityButton.width),
      );
      expect(
        abilityBadge.y + abilityBadge.height / 2,
        lessThanOrEqualTo(abilityButton.height),
      );
      abilityLabel.text = '99s';
      expect(
        abilityLabel.width * abilityLabel.scale.x,
        lessThanOrEqualTo(abilityButton.width - 8),
      );
      expect(
        abilityLabel.scale.x,
        greaterThanOrEqualTo(
          GameHudStyle.minimumButtonLabelSize /
              AppTypography.bitmapFontBaseSize,
        ),
      );
      if (previousAbilityLabelScale != null) {
        expect(
          abilityLabel.scale.x,
          greaterThanOrEqualTo(previousAbilityLabelScale),
        );
      }
      previousAbilityLabelScale = abilityLabel.scale.x;
    }
  });

  testWithFlameGame('HUD text and buttons stay readable in phone landscape', (
    game,
  ) async {
    final hud = await CombatHudComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: const EdgeInsets.fromLTRB(24, 12, 20, 14),
      showAbility: true,
      showKeyboardGuide: false,
      onPause: () {},
      onActivateAbility: () {},
    );
    await game.ensureAdd(hud);
    hud.onGameResize(Vector2(844, 390));

    final healthText = hud.children
        .whereType<TextComponent<SpriteFontRenderer>>()
        .first;
    final abilityButton = hud.children.whereType<AssetButtonComponent>().last;

    expect(
      healthText.scale.x,
      closeTo(AppTypography.bitmapScale(AppTypography.bodyLargeSize), 0.001),
    );
    expect(abilityButton.size, Vector2(72, 72));
    expect(abilityButton.labelFontSize, GameHudStyle.prominentButtonLabelSize);
  });
}

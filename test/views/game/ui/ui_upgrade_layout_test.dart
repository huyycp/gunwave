import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/components/asset_progress_bar_component.dart';
import 'package:gunwave/views/game/ui/components/combat_hud_component.dart';
import 'package:gunwave/views/game/ui/components/pause_menu_component.dart';
import 'package:gunwave/views/game/ui/components/stage_result_component.dart';

import 'campaign_ui_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWithFlameGame(
    'player health card and temporary notice occupy separate regions',
    (game) async {
      final hud = await CombatHudComponent.load(
        game.images,
        labels: testCampaignUiLabels(),
        safeAreaInsets: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        showAbility: true,
        showKeyboardGuide: false,
        onPause: () {},
        onActivateAbility: () {},
      );
      await game.ensureAdd(hud);
      for (final viewport in [Vector2(640, 360), Vector2(844, 390)]) {
        hud.onGameResize(viewport);
        hud.updateSnapshot(
          const CombatHudSnapshot(
            playerHealth: 100,
            playerMaxHealth: 100,
            abilityAvailable: true,
            abilityStatus: 'Ready',
          ),
        );
        hud.showNotice('Boss ahead');
        hud.update(0.2);
        final panels = hud.children.whereType<AssetPanelComponent>().toList();
        expect(panels, hasLength(2));
        expect(panels.first.isVisible, isTrue);
        expect(panels.last.isVisible, isTrue);
        expect(
          hud.children.whereType<AssetProgressBarComponent>(),
          hasLength(1),
        );
        expect(
          panels.first.toAbsoluteRect().overlaps(panels.last.toAbsoluteRect()),
          isFalse,
        );
      }
    },
  );

  testWithFlameGame('pause and reward failure copy fit narrow safe bounds', (
    game,
  ) async {
    const insets = EdgeInsets.fromLTRB(16, 16, 16, 16);
    final pause = await PauseMenuComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: insets,
      onResume: () {},
      onExitConfirmed: () {},
    );
    final result = await StageResultComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: insets,
      isSuccess: true,
      rewardLines: const [],
      progressMessage: 'Không lưu được tiến trình; chưa nhận phần thưởng',
      onRetry: () {},
      onCampaign: () {},
    );
    await game.ensureAdd(pause);
    await game.ensureAdd(result);
    for (final viewport in [Vector2(640, 360), Vector2(844, 390)]) {
      for (final modal in [pause, result]) {
        modal.onGameResize(viewport);
        final panel = modal.children
            .whereType<AssetPanelComponent>()
            .single
            .toAbsoluteRect();
        final text = modal.children
            .whereType<TextComponent<SpriteFontRenderer>>()
            .where((text) => text.text.isNotEmpty)
            .toList();
        for (final item in text) {
          final rect = item.toAbsoluteRect();
          expect(rect.left, greaterThanOrEqualTo(panel.left));
          expect(rect.right, lessThanOrEqualTo(panel.right));
          expect(rect.top, greaterThanOrEqualTo(panel.top));
          for (final button
              in modal.children.whereType<AssetButtonComponent>().where(
                (b) => b.isVisible,
              )) {
            expect(rect.overlaps(button.toAbsoluteRect()), isFalse);
          }
        }
        final buttons = modal.children
            .whereType<AssetButtonComponent>()
            .where((button) => button.isVisible)
            .toList();
        for (var i = 0; i < buttons.length; i++) {
          expect(buttons[i].height, greaterThanOrEqualTo(48));
          for (var j = i + 1; j < buttons.length; j++) {
            expect(
              buttons[i].toAbsoluteRect().overlaps(buttons[j].toAbsoluteRect()),
              isFalse,
            );
          }
        }
      }
    }
  });
}

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/components/stage_result_component.dart';

import 'campaign_ui_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithFlameGame('success result exposes retry, continue, and campaign', (
    game,
  ) async {
    var retries = 0;
    var continues = 0;
    var campaignReturns = 0;
    final result = await StageResultComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: EdgeInsets.zero,
      isSuccess: true,
      rewardLines: const ['100 GOLD'],
      onRetry: () => retries++,
      onContinue: () => continues++,
      onCampaign: () => campaignReturns++,
    );
    await game.ensureAdd(result);

    expect(result.canContinue, isTrue);
    expect(result.rewardLines, ['100 GOLD']);
    result.onGameResize(Vector2(640, 360));
    final panel = result.children.whereType<AssetPanelComponent>().single;
    final rewardIcon = result.children
        .whereType<TinySwordsRewardIconComponent>()
        .single;
    final rewardCard = result.children
        .whereType<PixelRewardCardComponent>()
        .single;
    expect(rewardIcon.isVisible, isTrue);
    expect(rewardCard.isVisible, isTrue);
    expect(panel.height, lessThan(332));
    final panelRect = panel.toAbsoluteRect();
    final iconRect = rewardIcon.toAbsoluteRect();
    final cardRect = rewardCard.toAbsoluteRect();
    expect(
      panelRect.contains(iconRect.topLeft) &&
          panelRect.contains(iconRect.bottomRight),
      isTrue,
    );
    expect(panelRect.center.dx, 320);
    expect(cardRect.contains(iconRect.center), isTrue);
    final title = result.children
        .whereType<TextComponent<SpriteFontRenderer>>()
        .first;
    expect(title.text, 'Completed');
    final rewardsHeader = result.children
        .whereType<TextComponent<SpriteFontRenderer>>()
        .singleWhere((text) => text.text == 'Rewards');
    final headerRect = rewardsHeader.toAbsoluteRect();
    expect(iconRect.right, lessThan(headerRect.left));
    expect(
      (iconRect.left + headerRect.right) / 2,
      closeTo(panelRect.center.dx, 1),
    );
    final compactTitleScale = title.scale.x;
    result.onGameResize(Vector2(900, 506));
    expect(title.scale.x, greaterThan(compactTitleScale));
    final buttons = result.children.whereType<AssetButtonComponent>().toList();
    expect(buttons, hasLength(3));
    for (var index = 0; index < buttons.length; index++) {
      final button = buttons[index];
      button.onTapDown(
        TapDownEvent(
          index + 1,
          game,
          TapDownDetails(globalPosition: Offset.zero),
        ),
      );
      button.onTapUp(
        TapUpEvent(
          index + 1,
          game,
          TapUpDetails(
            globalPosition: Offset.zero,
            kind: PointerDeviceKind.touch,
          ),
        ),
      );
    }

    expect(retries, 1);
    expect(continues, 1);
    expect(campaignReturns, 1);
  });

  testWithFlameGame(
    'replay result explains that first-clear rewards are claimed',
    (game) async {
      final result = await StageResultComponent.load(
        game.images,
        labels: testCampaignUiLabels(),
        safeAreaInsets: EdgeInsets.zero,
        isSuccess: true,
        rewardLines: const [],
        progressMessage: 'First clear rewards already claimed',
        onRetry: () {},
        onCampaign: () {},
      );
      await game.ensureAdd(result);

      expect(result.isSuccess, isTrue);
      expect(result.rewardLines, isEmpty);
      expect(result.progressMessage, 'First clear rewards already claimed');
    },
  );

  testWithFlameGame(
    'badge-only success leaves the reward icon hidden and actions clear',
    (game) async {
      final result = await StageResultComponent.load(
        game.images,
        labels: testCampaignUiLabels(),
        safeAreaInsets: EdgeInsets.zero,
        isSuccess: true,
        rewardLines: const [],
        onRetry: () {},
        onContinue: () {},
        onCampaign: () {},
      );
      await game.ensureAdd(result);
      result.onGameResize(Vector2(640, 360));

      final rewardIcon = result.children
          .whereType<TinySwordsRewardIconComponent>()
          .single;
      expect(rewardIcon.isVisible, isFalse);
      final buttons = result.children
          .whereType<AssetButtonComponent>()
          .where((button) => button.isVisible)
          .toList();
      expect(buttons, isNotEmpty);
    },
  );

  testWithFlameGame('failed result has no rewards or continue action', (
    game,
  ) async {
    var continueCalls = 0;
    final result = await StageResultComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: EdgeInsets.zero,
      isSuccess: false,
      rewardLines: const [],
      onRetry: () {},
      onContinue: () => continueCalls++,
      onCampaign: () {},
    );
    await game.ensureAdd(result);

    expect(result.canContinue, isFalse);
    expect(
      result.children
          .whereType<TinySwordsRewardIconComponent>()
          .single
          .isVisible,
      isFalse,
    );
    final buttons = result.children.whereType<AssetButtonComponent>().toList();
    expect(buttons, hasLength(3));
    expect(buttons[1].isVisible, isFalse);
    expect(buttons[1].enabled, isFalse);
    buttons[1].onTapDown(
      TapDownEvent(1, game, TapDownDetails(globalPosition: Offset.zero)),
    );
    buttons[1].onTapUp(
      TapUpEvent(
        1,
        game,
        TapUpDetails(
          globalPosition: Offset.zero,
          kind: PointerDeviceKind.touch,
        ),
      ),
    );
    expect(continueCalls, 0);
  });
}

import 'package:gunwave/views/game/combat/status_effect.dart';

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flame/components.dart';
import 'package:gunwave/data/data_sources/local/character_catalog_data_source.dart';
import 'package:gunwave/data/data_sources/local/campaign_content_data_source.dart';
import 'package:gunwave/data/models/campaign_stage_model.dart';
import 'package:gunwave/data/data_sources/local/campaign_hero_catalog.dart';
import 'package:gunwave/views/game/ui/campaign_ui_labels.dart';
import 'package:gunwave/data/constants/game/game_map.dart';
import 'package:gunwave/views/game/ui/components/combat_hud_component.dart';
import 'package:gunwave/views/game/ui/components/pause_menu_component.dart';
import 'package:gunwave/views/game/ui/components/stage_result_component.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/l10n/app_localizations.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_game.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';

import 'rpg_menu_test_support.dart';

// Opt-in rendered fixtures, not device screenshots or pixel-equality goldens.
// flutter test --dart-define=UI_CAPTURE_DIR=/tmp/gunwave-ui-captures ...
void main() {
  const destination = String.fromEnvironment('UI_CAPTURE_DIR');
  TestWidgetsFlutterBinding.ensureInitialized();
  late CharacterCatalogContent catalog;
  late List<CampaignStageModel> stages;
  setUpAll(() async {
    if (destination.isNotEmpty) {
      catalog = await AssetCharacterCatalogDataSource().loadCatalog();
      stages = await AssetCampaignContentDataSource().loadStages();
    }
  });
  for (final language in ['en', 'vi']) {
    for (final viewport in [
      const Size(640, 360),
      const Size(844, 390),
      const Size(1024, 768),
      const Size(1280, 720),
      const Size(1920, 1080),
    ]) {
      for (final page in RpgMenuPage.values) {
        testWidgets('capture $language ${page.name} $viewport', (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final strings = await AppLocalizations.delegate.load(
            Locale(language),
          );
          final game = RpgMenuGame(
            snapshot: testRpgMenuSnapshot(
              stages: stages,
              shopHeroes: catalog.characters,
              ownedHeroes: [CampaignHeroCatalog.starter],
              gold: 100,
            ),
            labels: RpgMenuLabels.fromLocalizations(strings),
            actions: testRpgMenuActions(),
            safeAreaInsets: const EdgeInsets.fromLTRB(12, 16, 12, 16),
            initialPage: page,
            showHubBackButton: false,
            isStandaloneHeroLoadout: false,
          );
          final key = GlobalKey();
          await tester.runAsync(() async {
            await tester.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: RepaintBoundary(
                  key: key,
                  child: GameWidget(game: game),
                ),
              ),
            );
            await tester.pump();
            await game.ready();
            game.update(0.016);
            await tester.pump();
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            final file = File(
              '$destination/$language-${page.routeName}-${viewport.width.toInt()}x${viewport.height.toInt()}.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
          });
          await tester.pumpWidget(const SizedBox.shrink());
        }, skip: destination.isEmpty);
      }

      for (final state in [
        'combat',
        'pause',
        'victory',
        'defeat',
        'save-failure',
        'already-claimed',
      ]) {
        testWidgets('capture $language $state $viewport', (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final strings = await AppLocalizations.delegate.load(
            Locale(language),
          );
          final labels = _campaignLabels(strings);
          final game = FlameGame();
          const insets = EdgeInsets.fromLTRB(12, 16, 12, 16);
          await tester.runAsync(() async {
            final key = GlobalKey();
            await tester.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: RepaintBoundary(
                  key: key,
                  child: GameWidget(game: game),
                ),
              ),
            );
            await tester.pump();
            await game.ready();
            // The real menu island is a neutral background for isolated HUD/modal fixtures.
            game.images.prefix = '';
            final island = await game.images.load(GameMaps.forest.imagePath);
            final zoom = math.max(
              viewport.width / island.width,
              viewport.height / island.height,
            );
            final background = SpriteComponent(
              sprite: Sprite(island),
              size: Vector2(island.width.toDouble(), island.height.toDouble()),
              scale: Vector2.all(zoom),
              position: Vector2(
                (viewport.width - island.width * zoom) / 2,
                (viewport.height - island.height * zoom) / 2,
              ),
            );
            await game.ensureAdd(background);
            if (state == 'combat') {
              final hud = await CombatHudComponent.load(
                game.images,
                labels: labels,
                safeAreaInsets: insets,
                showAbility: true,
                showKeyboardGuide: false,
                abilityStyle: AbilityVisualStyle.flameBrand,
                onPause: () {},
                onActivateAbility: () {},
              );
              await game.ensureAdd(hud);
              hud.onGameResize(Vector2(viewport.width, viewport.height));
              hud.updateSnapshot(
                CombatHudSnapshot(
                  playerEffects: const [
                    ActiveStatusEffect(
                      key: 'bulwark',
                      remaining: 8,
                      isDebuff: false,
                    ),
                    ActiveStatusEffect(
                      key: 'power_break',
                      charges: 3,
                      isDebuff: false,
                    ),
                    ActiveStatusEffect(
                      key: 'hex_seal',
                      remaining: 2.1,
                      isDebuff: true,
                    ),
                  ],
                  abilityCooldownSeconds: 6,
                  abilityCooldownProgress: .6,
                  abilityActive: true,
                  abilityCharges: 3,
                  playerHealth: 72,
                  playerMaxHealth: 100,
                  abilityAvailable: false,
                  abilityStatus: labels.abilityCooldown(6),
                ),
              );
            } else if (state == 'pause') {
              final pause = await PauseMenuComponent.load(
                game.images,
                labels: labels,
                safeAreaInsets: insets,
                onResume: () {},
                onExitConfirmed: () {},
              );
              await game.ensureAdd(pause);
              pause.onGameResize(Vector2(viewport.width, viewport.height));
            } else {
              final result = await StageResultComponent.load(
                game.images,
                labels: labels,
                safeAreaInsets: insets,
                isSuccess: state != 'defeat',
                rewardLines: state == 'victory' ? ['100 ${strings.gold}'] : [],
                progressMessage: state == 'save-failure'
                    ? labels.progressSaveFailed
                    : state == 'already-claimed'
                    ? labels.rewardsAlreadyClaimed
                    : null,
                onRetry: () {},
                onCampaign: () {},
                onContinue: state == 'victory' ? () {} : null,
              );
              await game.ensureAdd(result);
              result.onGameResize(Vector2(viewport.width, viewport.height));
            }
            await tester.pump();
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            final file = File(
              '$destination/$language-$state-${viewport.width.toInt()}x${viewport.height.toInt()}.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
          });
          await tester.pumpWidget(const SizedBox.shrink());
        }, skip: destination.isEmpty);
      }
    }
  }
}

CampaignUiLabels _campaignLabels(AppLocalizations strings) {
  return CampaignUiLabels(
    health: strings.healthPoints,
    specialAbility: strings.specialAbility,
    ready: strings.abilityReady,
    paused: strings.paused,
    resume: strings.resume,
    exitStage: strings.exitStage,
    exitConfirmation: strings.pauseExitPrompt,
    completed: strings.completed,
    failed: strings.failed,
    rewards: strings.rewards,
    rewardsAlreadyClaimed: strings.campaignRewardsAlreadyClaimed,
    progressSaveFailed: strings.campaignProgressSaveFailed,
    retry: strings.retry,
    continueCampaign: strings.continueCampaign,
    campaign: strings.campaign,
    keyboardGuide: strings.keyboardControlsGuide,
    keyboardAbilityGuide: strings.keyboardAbilityControlsGuide,
    gestureInputUnavailable: strings.gestureInputUnavailable,
    abilityCooldown: strings.abilityCooldownHud,
    abilityActive: strings.abilityActiveHud,
  );
}

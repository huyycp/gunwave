import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/models/reward_model.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/painting.dart';
import 'package:gunwave/l10n/app_localizations_vi.dart';
import 'package:gunwave/data/data_sources/local/campaign_hero_catalog.dart';
import 'package:gunwave/views/rpg_ui/scenes/home_hub_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/hero_loadout_scene.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/scenes/shop_scene.dart';

import 'rpg_menu_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final vietnamese in [false, true]) {
    for (final page in RpgMenuPage.values) {
      testWithGame(
        '${page.name} fits ${vietnamese ? 'VI' : 'EN'} screens with separate touch targets',
        () => testRpgMenuGame(
          initialPage: page,
          snapshot: testRpgMenuSnapshot(
            stages: [
              testCampaignStage().copyWith(
                rewards: const [
                  RewardModel(type: RewardType.gold, amount: 100),
                  RewardModel(type: RewardType.sp, amount: 25),
                ],
              ),
            ],
            ownedHeroes: page == RpgMenuPage.heroLoadout
                ? [CampaignHeroCatalog.starter]
                : null,
          ),
          labels: vietnamese
              ? RpgMenuLabels.fromLocalizations(AppLocalizationsVi())
              : null,
          safeAreaInsets: const EdgeInsets.fromLTRB(12, 16, 12, 16),
        ),
        (game) async {
          await game.ready();
          for (final viewport in [
            Vector2(640, 360),
            Vector2(844, 390),
            Vector2(1024, 768),
            Vector2(1280, 720),
            Vector2(1920, 1080),
          ]) {
            game.onGameResize(viewport);
            final scene = activeRpgMenuScene(game);
            expectRpgMenuLayoutWithinViewport(scene, viewport);
            if (page == RpgMenuPage.stageBriefing) {
              final panel = scene.children
                  .whereType<AssetPanelComponent>()
                  .single
                  .toAbsoluteRect();
              final text = scene.children
                  .whereType<TextComponent<SpriteFontRenderer>>()
                  .where((text) => text.text.isNotEmpty)
                  .toList();
              final stageLabel = text.first.toAbsoluteRect();
              expect(
                panel.contains(stageLabel.topLeft) &&
                    panel.contains(stageLabel.bottomRight),
                isTrue,
                reason: 'Stage label leaves the panel at $viewport',
              );
              for (var i = 0; i < text.length; i++) {
                for (var j = i + 1; j < text.length; j++) {
                  expect(
                    text[i].toAbsoluteRect().overlaps(text[j].toAbsoluteRect()),
                    isFalse,
                    reason:
                        '${text[i].text} overlaps ${text[j].text} at $viewport',
                  );
                }
              }
              final playButton = scene.children
                  .whereType<AssetButtonComponent>()
                  .last;
              for (final reward in text.where(
                (component) =>
                    component.text.contains('100') ||
                    component.text.contains('25'),
              )) {
                expect(
                  reward.toAbsoluteRect().overlaps(playButton.toAbsoluteRect()),
                  isFalse,
                  reason: '${reward.text} overlaps Play at $viewport',
                );
              }
            }
            if (page == RpgMenuPage.heroLoadout) {
              final panel = scene.children
                  .whereType<AssetPanelComponent>()
                  .first
                  .toAbsoluteRect();
              final detail = scene.children
                  .whereType<TextComponent<SpriteFontRenderer>>()
                  .singleWhere((item) => item.text.contains('Reduce incoming'))
                  .toAbsoluteRect();
              expect(
                panel.contains(detail.topLeft) &&
                    panel.contains(detail.bottomRight),
                isTrue,
                reason:
                    'Hero ability description leaves its panel at $viewport',
              );
            }
            final buttons = scene.children
                .whereType<AssetButtonComponent>()
                .where((button) => button.isVisible)
                .toList();
            for (var i = 0; i < buttons.length; i++) {
              final rect = buttons[i].toAbsoluteRect();
              expect(rect.width, greaterThanOrEqualTo(48 - 0.01));
              expect(rect.height, greaterThanOrEqualTo(48 - 0.01));
              for (var j = i + 1; j < buttons.length; j++) {
                expect(
                  rect
                      .inflate(3.9)
                      .overlaps(buttons[j].toAbsoluteRect().inflate(3.9)),
                  isFalse,
                  reason:
                      '${page.name}: ${buttons[i].label} has less than 8px clearance from ${buttons[j].label} at $viewport',
                );
              }
            }
          }
        },
      );
    }
  }
  testWithGame(
    'Tab and Enter operate visible menu actions with distinct focus',
    () => testRpgMenuGame(initialPage: RpgMenuPage.homeHub),
    (game) async {
      await game.ready();
      for (var index = 0; index < 4; index++) {
        game.onKeyEvent(
          const KeyDownEvent(
            physicalKey: PhysicalKeyboardKey.tab,
            logicalKey: LogicalKeyboardKey.tab,
            timeStamp: Duration.zero,
          ),
          {LogicalKeyboardKey.tab},
        );
        expect(
          activeRpgMenuScene(game).children
              .whereType<AssetButtonComponent>()
              .where((button) => button.focused),
          hasLength(1),
        );
      }
      game.onKeyEvent(
        const KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.enter,
          logicalKey: LogicalKeyboardKey.enter,
          timeStamp: Duration.zero,
        ),
        {LogicalKeyboardKey.enter},
      );
      await game.ready();
      expect(game.router.currentRoute.name, RpgMenuPage.campaignMap.routeName);
    },
  );

  testWithGame(
    'reduced motion freezes decorative island movement',
    () => testRpgMenuGame(initialPage: RpgMenuPage.homeHub, reduceMotion: true),
    (game) async {
      await game.ready();
      final home = activeRpgMenuScene(game) as HomeHubScene;
      final start = home.islandHeroes.single.position.clone();
      for (var i = 0; i < 60; i++) {
        game.update(1 / 60);
      }
      expect(home.islandHeroes.single.position, start);
    },
  );

  testWithGame(
    'Loadout Back returns to its entry page after a Shop visit',
    () => testRpgMenuGame(initialPage: RpgMenuPage.stageBriefing),
    (game) async {
      await game.ready();
      game.navigate(RpgMenuPage.heroLoadout);
      await game.ready();
      expect(
        (activeRpgMenuScene(game) as HeroLoadoutScene).backPage,
        RpgMenuPage.stageBriefing,
      );
      game.navigate(RpgMenuPage.shop);
      await game.ready();
      game.navigate(RpgMenuPage.heroLoadout);
      await game.ready();
      expect(
        (activeRpgMenuScene(game) as HeroLoadoutScene).backPage,
        RpgMenuPage.stageBriefing,
      );
    },
  );

  testWithGame(
    'returning to Briefing uses the latest selected hero',
    () => testRpgMenuGame(initialPage: RpgMenuPage.stageBriefing),
    (game) async {
      await game.ready();
      game.navigate(RpgMenuPage.heroLoadout);
      await game.ready();
      game.updateSnapshot(
        testRpgMenuSnapshot(ownedHeroes: [testHero(id: 'latest_hero')]),
      );
      game.navigate(RpgMenuPage.stageBriefing);
      await game.ready();
      expect(activeRpgMenuScene(game).snapshot.selectedHero!.id, 'latest_hero');
    },
  );

  testWithGame(
    'Shop keeps the entire catalog reachable after rotation',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.shop,
      snapshot: testRpgMenuSnapshot(
        shopHeroes: [
          for (var i = 0; i < 9; i++)
            testHero(id: 'hero_$i').copyWith(name: 'Warrior $i'),
        ],
      ),
    ),
    (game) async {
      await game.ready();
      game.onGameResize(Vector2(640, 360));
      final shop = activeRpgMenuScene(game) as ShopScene;
      expect(shop.catalogCount, 9);
      expect(shop.scrollContent.maxOffset, greaterThan(0));
      final seen = <String>{};
      for (
        var offset = 0.0;
        offset <= shop.scrollContent.maxOffset + shop.scrollContent.height;
        offset += shop.scrollContent.height / 2
      ) {
        shop.scrollContent.scrollTo(offset);
        seen.addAll(shop.visibleHeroIds);
      }
      expect(seen, hasLength(9));
      game.onGameResize(Vector2(844, 390));
      expect(
        shop.scrollContent.offset,
        lessThanOrEqualTo(shop.scrollContent.maxOffset),
      );
      expect(shop.visibleHeroIds, isNotEmpty);
    },
  );
}

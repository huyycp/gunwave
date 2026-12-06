import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_game.dart';
import 'package:gunwave/views/rpg_ui/scenes/home_hub_scene.dart';

import 'rpg_menu_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithGame(
    'Home has four actions, no cards, and Play opens stage selection',
    () => testRpgMenuGame(initialPage: RpgMenuPage.homeHub),
    (game) async {
      await game.ready();
      final hub = activeRpgMenuScene(game) as HomeHubScene;
      final buttons = hub.children.whereType<AssetButtonComponent>().toList();
      expect(buttons.map((b) => b.label), [
        'Hero Loadout',
        'Shop',
        'Settings',
        'Play',
      ]);
      expect(hub.children.whereType<AssetPanelComponent>(), isEmpty);
      _tap(buttons.last, game);
      await game.ready();
      expect(game.router.currentRoute.name, RpgMenuPage.campaignMap.routeName);
    },
  );

  testWithGame(
    'Home controls fit landscape viewports without overlap',
    () => testRpgMenuGame(initialPage: RpgMenuPage.homeHub),
    (game) async {
      await game.ready();
      final hub = activeRpgMenuScene(game) as HomeHubScene;
      for (final viewport in [
        Vector2(640, 360),
        Vector2(844, 390),
        Vector2(1280, 720),
        Vector2(1920, 1080),
      ]) {
        game.onGameResize(viewport);
        final buttons = hub.children.whereType<AssetButtonComponent>().toList();
        final logo = hub.children
            .whereType<TextComponent<SpriteFontRenderer>>()
            .singleWhere((text) => text.text == 'Gunwave')
            .toAbsoluteRect();
        final settings = buttons
            .singleWhere((b) => b.label == 'Settings')
            .toAbsoluteRect();
        final play = buttons
            .singleWhere((b) => b.label == 'Play')
            .toAbsoluteRect();
        expect(logo.left, lessThan(viewport.x / 2));
        expect(logo.top, lessThan(viewport.y / 2));
        expect(logo.right, lessThan(settings.left));
        expect(settings.center.dx, greaterThan(viewport.x / 2));
        expect(settings.center.dy, lessThan(viewport.y / 2));
        expect(play.center.dx, greaterThan(viewport.x / 2));
        expect(play.center.dy, greaterThan(viewport.y / 2));
        for (final label in ['Hero Loadout', 'Shop']) {
          final rect = buttons
              .singleWhere((b) => b.label == label)
              .toAbsoluteRect();
          expect(rect.center.dx, lessThan(viewport.x / 2));
          expect(rect.center.dy, greaterThan(viewport.y / 2));
        }
        for (var i = 0; i < buttons.length; i++) {
          final rect = buttons[i].toAbsoluteRect();
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.top, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(viewport.x));
          expect(rect.bottom, lessThanOrEqualTo(viewport.y));
          for (var j = i + 1; j < buttons.length; j++) {
            expect(rect.overlaps(buttons[j].toAbsoluteRect()), isFalse);
          }
        }
      }
    },
  );

  testWithGame(
    'Hero action remains available with no owned heroes',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.homeHub,
      snapshot: testRpgMenuSnapshot(ownedHeroes: []),
    ),
    (game) async {
      await game.ready();
      final hub = activeRpgMenuScene(game) as HomeHubScene;
      expect(hub.islandHeroes, isEmpty);
      _tap(
        hub.children.whereType<AssetButtonComponent>().singleWhere(
          (b) => b.label == 'Hero Loadout',
        ),
        game,
      );
      await game.ready();
      expect(game.router.currentRoute.name, RpgMenuPage.heroLoadout.routeName);
    },
  );

  testWithGame(
    'Play stays disabled while Home data loads',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.homeHub,
      snapshot: testRpgMenuSnapshot(isLoading: true),
    ),
    (game) async {
      await game.ready();
      final play = activeRpgMenuScene(game).children
          .whereType<AssetButtonComponent>()
          .singleWhere((b) => b.label == 'Play');
      expect(play.enabled, isFalse);
    },
  );

  var selected = -1;
  testWithGame(
    'Owned heroes move in the actual component tree and can be selected',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.homeHub,
      snapshot: testRpgMenuSnapshot(
        ownedHeroes: [
          testHero(),
          testHero(id: 'second'),
        ],
        shopHeroes: [testHero(id: 'unowned')],
      ),
      actions: testRpgMenuActions(onSelectHero: (index) => selected = index),
    ),
    (game) async {
      await game.ready();
      final hub = activeRpgMenuScene(game) as HomeHubScene;
      expect(hub.islandHeroes, hasLength(2));
      for (final viewport in [Vector2(844, 390), Vector2(1280, 720)]) {
        game.onGameResize(viewport);
        for (final actor in hub.islandHeroes) {
          final sprite = actor.children
              .whereType<SpriteAnimationComponent>()
              .single;
          expect(
            sprite.width,
            GameMenuStyle.spriteFrameSize * GameMenuStyle.islandHeroWorldScale,
          );
          expect(
            actor.width * actor.worldScale,
            closeTo(GameMenuStyle.islandHeroTouchSize, 0.001),
          );
        }
      }

      final starts = [for (final h in hub.islandHeroes) h.position.clone()];
      for (var frame = 0; frame < 180; frame++) {
        game.update(1 / 60);
      }
      for (var i = 0; i < hub.islandHeroes.length; i++) {
        expect(
          hub.islandHeroes[i].position.distanceTo(starts[i]),
          greaterThan(64),
        );
      }
      hub.selectIslandHero(1);
      expect(selected, 1);
      expect(hub.islandHeroes.where((h) => h.selected).single.heroIndex, 1);
    },
  );
}

void _tap(AssetButtonComponent button, RpgMenuGame game) {
  button.onTapDown(
    TapDownEvent(1, game, TapDownDetails(globalPosition: Offset.zero)),
  );
  button.onTapUp(
    TapUpEvent(
      1,
      game,
      TapUpDetails(globalPosition: Offset.zero, kind: PointerDeviceKind.touch),
    ),
  );
}

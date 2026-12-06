import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/data/data_sources/local/campaign_hero_catalog.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/scenes/shop_scene.dart';
import 'package:gunwave/views/rpg_ui/components/scrollable_menu_content.dart';

import 'rpg_menu_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var purchases = 0;

  testWithGame(
    'drag cancels purchase and clipped cards cannot receive outside taps',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.shop,
      snapshot: testRpgMenuSnapshot(
        shopHeroes: [for (var i = 0; i < 12; i++) testHero(id: 'shop_$i')],
        gold: 100,
      ),
      actions: testRpgMenuActions(
        onPurchase: (_) async {
          purchases++;
        },
      ),
    ),
    (game) async {
      await game.ready();
      game.onGameResize(Vector2(640, 360));
      final shop = activeRpgMenuScene(game) as ShopScene;
      final scroll = shop.scrollContent;
      final buy = scroll.content.children
          .whereType<AssetButtonComponent>()
          .first;
      final before = purchases;
      buy.onTapDown(
        TapDownEvent(1, game, TapDownDetails(globalPosition: Offset.zero)),
      );
      scroll.onDragStart(
        DragStartEvent(1, game, DragStartDetails(globalPosition: Offset.zero)),
      );
      final update = DragUpdateEvent(
        1,
        game,
        DragUpdateDetails(
          globalPosition: Offset.zero,
          delta: const Offset(0, -60),
        ),
      );
      update.renderingTrace.add((start: Vector2.zero(), end: Vector2(0, -60)));
      scroll.onDragUpdate(update);
      buy.onTapUp(
        TapUpEvent(
          1,
          game,
          TapUpDetails(
            globalPosition: Offset.zero,
            kind: PointerDeviceKind.touch,
          ),
        ),
      );
      expect(purchases, before);
      expect(scroll.offset, greaterThan(0));
      expect(scroll.componentsAtPoint(Vector2(-1, 5)), isEmpty);
      final offset = scroll.offset;
      shop.applySnapshot(shop.snapshot);
      expect(shop.scrollContent.offset, offset);
      scroll.scrollTo(double.maxFinite);
      expect(scroll.offset, scroll.maxOffset);
      expect(shop.visibleHeroIds, contains('shop_11'));
      expect(scroll, isA<ScrollableMenuContent>());
    },
  );

  testWithGame(
    'Shop disables unaffordable purchases and forwards affordable ones',
    () {
      return testRpgMenuGame(
        initialPage: RpgMenuPage.shop,
        snapshot: testRpgMenuSnapshot(
          ownedHeroes: [testHero()],
          shopHeroes: [
            testHero(id: 'hero_affordable'),
            testHero(id: 'hero_costly').copyWith(price: 500),
          ],
          gold: 100,
        ),
        actions: testRpgMenuActions(
          onPurchase: (_) async {
            purchases++;
          },
        ),
      );
    },
    (game) async {
      await game.ready();
      final buttons = activeRpgMenuScene(game)
          .descendants()
          .whereType<AssetButtonComponent>()
          .where((button) => button.isVisible)
          .toList();
      final text = activeRpgMenuScene(game)
          .descendants()
          .whereType<TextComponent<SpriteFontRenderer>>()
          .map((component) => component.text);
      expect(buttons, hasLength(3));
      expect(text, contains('Gold: 100'));
      expect(buttons[1].label, 'Buy');
      expect(buttons[2].label, 'Buy');
      expect(text, contains('50 Gold'));
      expect(text, contains('500 Gold'));
      expect(buttons[1].enabled, isTrue);
      expect(buttons[2].enabled, isFalse);
      final scene = activeRpgMenuScene(game) as ShopScene;
      final panel = scene.descendants().whereType<AssetPanelComponent>().first;
      game.onGameResize(Vector2(640, 360));
      expect(panel.width, lessThan(640 * 0.96));
      expect(panel.height, lessThan(360 * 0.94));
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
      expect(purchases, 1);
    },
  );

  testWithGame(
    'Shop explains an empty local catalog',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.shop,
      snapshot: testRpgMenuSnapshot(shopHeroes: const []),
    ),
    (game) async {
      await game.ready();
      final scene = activeRpgMenuScene(game) as ShopScene;
      final labels = scene
          .descendants()
          .whereType<TextComponent<SpriteFontRenderer>>()
          .map((component) => component.text);
      expect(labels, contains('No heroes'));
      expect(
        scene.descendants().whereType<AssetButtonComponent>().where(
          (button) => button.isVisible,
        ),
        hasLength(1),
      );
    },
  );

  testWithGame(
    'Shop previews the local starter hero for solo play',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.shop,
      snapshot: testRpgMenuSnapshot(
        ownedHeroes: [CampaignHeroCatalog.starter],
        shopHeroes: [CampaignHeroCatalog.starter],
      ),
    ),
    (game) async {
      await game.ready();
      final scene = activeRpgMenuScene(game) as ShopScene;
      expect(
        scene.descendants().whereType<SpriteAnimationComponent>(),
        hasLength(1),
      );
      final starterButton = scene
          .descendants()
          .whereType<AssetButtonComponent>()
          .where((button) => button.isVisible)
          .singleWhere((button) => button.label == 'Owned');
      expect(starterButton.enabled, isFalse);
      expect(
        scene.descendants().whereType<TextComponent<SpriteFontRenderer>>().map(
          (component) => component.text,
        ),
        isNot(contains('Sign in to buy more heroes')),
      );

      game.onGameResize(Vector2(640, 360));
      final cardPanel = scene
          .descendants()
          .whereType<AssetPanelComponent>()
          .last;
      final preview = scene
          .descendants()
          .whereType<SpriteAnimationComponent>()
          .single;
      final purchaseButton = scene
          .descendants()
          .whereType<AssetButtonComponent>()
          .where((button) => button.isVisible)
          .singleWhere((button) => button.label == 'Owned');
      expect(
        preview.position.y + preview.height / 2,
        lessThan(purchaseButton.position.y - purchaseButton.height / 2),
      );
      expect(
        purchaseButton.position.x - purchaseButton.width / 2,
        greaterThanOrEqualTo(cardPanel.position.x),
      );
      expect(
        purchaseButton.position.x + purchaseButton.width / 2,
        lessThanOrEqualTo(cardPanel.position.x + cardPanel.width),
      );
    },
  );

  testWithGame(
    'Shop recognizes the starter sprite as an owned local hero',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.shop,
      snapshot: testRpgMenuSnapshot(
        ownedHeroes: [CampaignHeroCatalog.starter],
        shopHeroes: [testHero(id: 'remote_blue')],
      ),
    ),
    (game) async {
      await game.ready();
      final button = activeRpgMenuScene(game)
          .descendants()
          .whereType<AssetButtonComponent>()
          .where((button) => button.isVisible)
          .singleWhere((button) => button.label == 'Owned');
      expect(button.label, 'Owned');
      expect(button.enabled, isFalse);
    },
  );
}

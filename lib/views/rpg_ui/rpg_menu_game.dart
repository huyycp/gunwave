import 'package:flame/game.dart';
import 'package:gunwave/views/rpg_ui/components/scrollable_menu_content.dart';
import 'package:flame/events.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/scenes/campaign_map_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/hero_loadout_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/home_hub_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/rpg_menu_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/settings_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/shop_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/stage_briefing_scene.dart';

/// Flame RouterComponent host for the campaign hub and its menu scenes.
class RpgMenuGame extends FlameGame with KeyboardEvents {
  RpgMenuGame({
    required this.snapshot,
    required this.labels,
    required this.actions,
    required this.safeAreaInsets,
    required this.initialPage,
    required this.showHubBackButton,
    required this.isStandaloneHeroLoadout,
    this.loadoutBackPage = RpgMenuPage.stageBriefing,
    this.reduceMotion = false,
  });

  final bool reduceMotion;

  @override
  void update(double dt) => super.update(reduceMotion ? 0 : dt);

  RpgMenuSnapshot snapshot;
  final RpgMenuLabels labels;
  final RpgMenuActions actions;
  final EdgeInsets safeAreaInsets;
  final RpgMenuPage initialPage;
  final bool showHubBackButton;
  final bool isStandaloneHeroLoadout;
  RpgMenuPage loadoutBackPage;

  late final RouterComponent router = RouterComponent(
    initialRoute: initialPage.routeName,
    routes: {
      for (final page in RpgMenuPage.values)
        page.routeName: Route(() => _buildScene(page), maintainState: false),
    },
  );

  @override
  Future<void> onLoad() async {
    images.prefix = '';
    await super.onLoad();
    add(router);
  }

  /// Updates the data source used when the router next builds a scene.
  void updateSnapshot(RpgMenuSnapshot value) {
    snapshot = value;
    if (!isLoaded) return;
    for (final scene
        in router.currentRoute.children.whereType<RpgMenuScene>()) {
      scene.applySnapshot(value);
    }
  }

  AssetButtonComponent? _focusedButton;

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is! KeyDownEvent || !isLoaded) return KeyEventResult.ignored;
    final scene = router.currentRoute.children
        .whereType<RpgMenuScene>()
        .firstOrNull;
    if (scene == null) return KeyEventResult.ignored;
    final buttons =
        scene
            .descendants()
            .whereType<AssetButtonComponent>()
            .where((button) => button.isVisible && button.enabled)
            .toList()
          ..sort((a, b) {
            final row = a.toAbsoluteRect().center.dy.compareTo(
              b.toAbsoluteRect().center.dy,
            );
            return row == 0
                ? a.toAbsoluteRect().left.compareTo(b.toAbsoluteRect().left)
                : row;
          });
    if (buttons.isEmpty) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      final index = _focusedButton == null
          ? -1
          : buttons.indexOf(_focusedButton!);
      final reverse =
          keysPressed.contains(LogicalKeyboardKey.shiftLeft) ||
          keysPressed.contains(LogicalKeyboardKey.shiftRight);
      _focusedButton?.focused = false;
      _focusedButton =
          buttons[(reverse
                    ? (index < 0 ? buttons.length - 1 : index - 1)
                    : index + 1) %
                buttons.length]
            ..focused = true;
      final parent = _focusedButton!.parent;
      if (parent?.parent case final ScrollableMenuContent scroll) {
        scroll.ensureVisible(_focusedButton!);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      if (buttons.contains(_focusedButton)) {
        _focusedButton!.onPressed?.call();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void scrollAt(Vector2 point, double delta) {
    final scroll = componentsAtPoint(point)
        .whereType<ScrollableMenuContent>()
        .firstOrNull;
    scroll?.scrollBy(delta);
  }

  /// Routes menu taps through Flame's scene stack.
  void navigate(RpgMenuPage page) {
    _focusedButton?.focused = false;
    _focusedButton = null;
    if (page == RpgMenuPage.heroLoadout && isLoaded) {
      final current = RpgMenuPage.values.firstWhere(
        (value) => value.routeName == router.currentRoute.name,
      );
      if (current != RpgMenuPage.shop) loadoutBackPage = current;
    }
    actions.onPageChanged(page);
    router.pushReplacementNamed(page.routeName);
  }

  RpgMenuScene _buildScene(RpgMenuPage page) {
    final common = (
      snapshot: snapshot,
      labels: labels,
      actions: actions,
      safeAreaInsets: safeAreaInsets,
      onNavigate: navigate,
    );
    return switch (page) {
      RpgMenuPage.homeHub => HomeHubScene(
        snapshot: common.snapshot,
        labels: common.labels,
        actions: common.actions,
        safeAreaInsets: common.safeAreaInsets,
        onNavigate: common.onNavigate,
        showBackButton: showHubBackButton,
      ),
      RpgMenuPage.campaignMap => CampaignMapScene(
        snapshot: common.snapshot,
        labels: common.labels,
        actions: common.actions,
        safeAreaInsets: common.safeAreaInsets,
        onNavigate: common.onNavigate,
      ),
      RpgMenuPage.stageBriefing => StageBriefingScene(
        snapshot: common.snapshot,
        labels: common.labels,
        actions: common.actions,
        safeAreaInsets: common.safeAreaInsets,
        onNavigate: common.onNavigate,
      ),
      RpgMenuPage.heroLoadout => HeroLoadoutScene(
        snapshot: common.snapshot,
        labels: common.labels,
        actions: common.actions,
        safeAreaInsets: common.safeAreaInsets,
        onNavigate: common.onNavigate,
        backToHost: isStandaloneHeroLoadout,
        backPage: loadoutBackPage,
      ),
      RpgMenuPage.shop => ShopScene(
        snapshot: common.snapshot,
        labels: common.labels,
        actions: common.actions,
        safeAreaInsets: common.safeAreaInsets,
        onNavigate: common.onNavigate,
      ),
      RpgMenuPage.settings => SettingsScene(
        snapshot: common.snapshot,
        labels: common.labels,
        actions: common.actions,
        safeAreaInsets: common.safeAreaInsets,
        onNavigate: common.onNavigate,
      ),
    };
  }
}

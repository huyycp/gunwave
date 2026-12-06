import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/services.dart';
import 'package:gunwave/data/constants/game/game_color.dart';
import 'package:gunwave/data/constants/app_constant.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/data/constants/game/game_ui.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/rpg_ui/island/island_hero_component.dart';
import 'package:gunwave/views/rpg_ui/island/island_navigation.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/scenes/rpg_menu_scene.dart';

/// Full-screen island background with owned heroes and four menu actions.
class HomeHubScene extends RpgMenuScene {
  HomeHubScene({
    required super.snapshot,
    required super.labels,
    required super.actions,
    required super.safeAreaInsets,
    required super.onNavigate,
    this.showBackButton = false,
  });

  final bool showBackButton;
  late final TextComponent<SpriteFontRenderer> _logo;
  late final AssetButtonComponent _heroButton;
  late final AssetButtonComponent _shopButton;
  late final AssetButtonComponent _settingsButton;
  late final AssetButtonComponent _playButton;
  AssetButtonComponent? _backButton;
  late final IslandNavigation _navigation;
  late final PositionComponent _island;
  final List<IslandHeroComponent> _heroes = [];
  late int _selectedHeroIndex;

  List<IslandHeroComponent> get islandHeroes => List.unmodifiable(_heroes);

  @override
  Future<void> loadScene() async {
    _selectedHeroIndex = snapshot.selectedHeroIndex;
    _navigation = IslandNavigation.fromJson(
      jsonDecode(await rootBundle.loadString(GameUiAssets.homeIslandNavigation))
          as Map<String, dynamic>,
    );
    _island = PositionComponent(size: background.size.clone(), priority: -80);
    add(_island);
    // Match the PNG water across the entire viewport: no navy surround or
    // rectangular preview frame. The island is the Home background itself.
    backdrop.paint.color = GameColors.islandWater;
    shade.paint.color = const Color(0x00000000);
    await _loadOwnedHeroes();
    // No separate logo artwork is bundled; use the existing pixel wordmark.
    _logo = addText(
      AppConstant.appName,
      light: true,
      fontSize: AppTypography.headlineLargeSize,
      anchor: Anchor.centerLeft,
    );
    _heroButton = await addButton(
      labels.heroLoadout,
      () => onNavigate(RpgMenuPage.heroLoadout),
      buttonSize: Vector2(180, 60),
    );
    _shopButton = await addButton(
      labels.shop,
      () => onNavigate(RpgMenuPage.shop),
      buttonSize: Vector2(180, 60),
    );
    _settingsButton = await addButton(
      labels.settings,
      () => onNavigate(RpgMenuPage.settings),
      buttonSize: Vector2(180, 60),
    );
    _playButton = await addButton(
      labels.play,
      () => onNavigate(RpgMenuPage.campaignMap),
      buttonSize: Vector2(220, 64),
      labelFontSize: GameHudStyle.prominentButtonLabelSize,
      enabled: !snapshot.isLoading && snapshot.stages.isNotEmpty,
    );
    if (showBackButton) {
      _backButton = await addButton(
        labels.back,
        actions.onBack,
        buttonSize: Vector2(100, 48),
        anchor: Anchor.topLeft,
      );
    }
  }

  @override
  void layoutScene() {
    final bounds = contentBounds;
    final scale = uiScale;
    final gap = GameMenuStyle.homeActionGap * scale;
    final margin = GameMenuStyle.homePageInset * scale;
    final left = bounds.left + margin;
    final right = bounds.right - margin;
    final top = bounds.top + margin;
    final bottom = bounds.bottom - margin;
    final width = math.max(1.0, right - left);
    final portrait = size.y > size.x;
    final buttonHeight = math.max(
      GameHudStyle.minimumTouchSize,
      GameMenuStyle.homeUtilityHeight * scale,
    );
    final playHeight = math.max(
      buttonHeight,
      GameMenuStyle.homePlayHeight * scale,
    );
    final settingsWidth = math.min(
      GameMenuStyle.homeSettingsWidth * scale,
      width * GameMenuStyle.homeSettingsWidthRatio,
    );
    _placeButton(
      _settingsButton,
      right - settingsWidth,
      top,
      settingsWidth,
      buttonHeight,
    );

    _logo.position = Vector2(left, top + buttonHeight / 2);
    final logoWidth = math.max(0.0, width - settingsWidth - gap);
    _logo.scale = Vector2.all(
      math.min(
        menuTextScale(_logo),
        _logo.width == 0 ? 1 : logoWidth / _logo.width,
      ),
    );

    final playWidth = math.min(
      GameMenuStyle.homePlayWidth * scale,
      width *
          (portrait
              ? GameMenuStyle.homePortraitPlayRatio
              : GameMenuStyle.homeLandscapePlayRatio),
    );
    final utilityWidth = math.min(
      GameMenuStyle.homeHeroShopWidth * scale,
      portrait ? width - playWidth - gap : (width - playWidth - gap * 2) / 2,
    );
    final footerHeight = portrait
        ? math.max(buttonHeight * 2 + gap, playHeight)
        : playHeight;
    final footerTop = bottom - footerHeight;
    // Hero/Shop belong together at bottom left; Play owns bottom right.
    if (portrait) {
      _placeButton(
        _heroButton,
        left,
        bottom - buttonHeight * 2 - gap,
        utilityWidth,
        buttonHeight,
      );
      _placeButton(
        _shopButton,
        left,
        bottom - buttonHeight,
        utilityWidth,
        buttonHeight,
      );
    } else {
      _placeButton(
        _heroButton,
        left,
        bottom - buttonHeight,
        utilityWidth,
        buttonHeight,
      );
      _placeButton(
        _shopButton,
        left + utilityWidth + gap,
        bottom - buttonHeight,
        utilityWidth,
        buttonHeight,
      );
    }
    _placeButton(
      _playButton,
      right - playWidth,
      bottom - playHeight,
      playWidth,
      playHeight,
    );

    final back = _backButton;
    if (back != null) {
      _placeButton(
        back,
        left,
        top + buttonHeight + gap,
        GameMenuStyle.homeBackWidth * scale,
        GameHudStyle.minimumTouchSize,
      );
    }
    _layoutIsland(
      Rect.fromLTRB(left, top + buttonHeight + gap, right, footerTop - gap),
    );
  }

  void _placeButton(
    AssetButtonComponent button,
    double x,
    double y,
    double width,
    double height,
  ) {
    button
      ..anchor = Anchor.topLeft
      ..size = Vector2(width, height)
      ..position = Vector2(x, y);
  }

  Future<void> _loadOwnedHeroes() async {
    if (_navigation.nodes.isEmpty) return;
    for (var index = 0; index < snapshot.ownedHeroes.length; index++) {
      final asset = snapshot.ownedHeroes[index].character;
      if (asset == null) continue;
      final key = asset.path.startsWith(game.images.prefix)
          ? asset.path.substring(game.images.prefix.length)
          : asset.path;
      final image = await game.images.load(key);
      SpriteAnimation animation(double row) => SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: GameMenuStyle.heroIdleFrameCount,
          stepTime: GameMenuStyle.previewFrameDuration,
          textureSize: Vector2.all(GameMenuStyle.spriteFrameSize),
          texturePosition: Vector2(0, row * GameMenuStyle.spriteFrameSize),
        ),
      );
      final actor = IslandHeroComponent(
        heroIndex: index,
        wander: IslandWander(
          _navigation,
          seed: index + 1,
          spawnIndex:
              index * _navigation.nodes.length ~/ snapshot.ownedHeroes.length,
        ),
        idle: animation(0),
        run: animation(1),
        selected: index == _selectedHeroIndex,
        onSelected: selectIslandHero,
      );
      actor.position.setValues(actor.wander.x, actor.wander.y);
      _heroes.add(actor);
      _island.add(actor);
    }
  }

  @override
  void applySnapshot(RpgMenuSnapshot value) {
    final previousIds = snapshot.ownedHeroes.map((h) => h.id).toList();
    super.applySnapshot(value);
    if (!isLoaded) return;
    _playButton.enabled = !value.isLoading && value.stages.isNotEmpty;
    _selectedHeroIndex = value.selectedHeroIndex;
    final nextIds = value.ownedHeroes.map((h) => h.id).toList();
    if (!_sameIds(previousIds, nextIds) ||
        _heroes.length != value.ownedHeroes.length) {
      for (final hero in _heroes) {
        hero.removeFromParent();
      }
      _heroes.clear();
      unawaited(_reloadHeroes());
      return;
    }
    for (final hero in _heroes) {
      hero.selected = hero.heroIndex == _selectedHeroIndex;
    }
  }

  Future<void> _reloadHeroes() async {
    await _loadOwnedHeroes();
    if (!isRemoving && !isRemoved && size.x > 0 && size.y > 0) {
      layoutScene();
    }
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void selectIslandHero(int index) {
    if (index < 0 || index >= snapshot.ownedHeroes.length) return;
    _selectedHeroIndex = index;
    for (final hero in _heroes) {
      hero.selected = hero.heroIndex == index;
    }
    actions.onSelectHero(index);
  }

  void _layoutIsland(Rect area) {
    final b = _navigation.bounds;
    final source = Rect.fromLTWH(b[0], b[1], b[2], b[3]);
    // Fill more of Home with the island; its outer water margin can sit
    // behind the corner controls. Heroes use this same map-space zoom.
    final safeArea = area.deflate(GameMenuStyle.homePageInset * uiScale);
    final mapScale =
        math.min(
          math.max(1, safeArea.width) / source.width,
          math.max(1, safeArea.height) / source.height,
        ) *
        GameMenuStyle.homeIslandZoom;
    final origin = Vector2(
      safeArea.center.dx - source.center.dx * mapScale,
      safeArea.center.dy - source.center.dy * mapScale,
    );
    background
      ..position = origin
      ..scale = Vector2.all(mapScale);
    _island
      ..position = origin.clone()
      ..scale = Vector2.all(mapScale);
    for (final hero in _heroes) {
      hero.resizeForScreen(mapScale);
    }
  }
}

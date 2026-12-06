import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/text.dart';
import 'package:flutter/foundation.dart' show ValueChanged, VoidCallback;
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:gunwave/data/constants/game/game_button.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/data/constants/game/game_map.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/data/constants/game/game_monster.dart';
import 'package:gunwave/data/models/character_model.dart';
import 'package:gunwave/data/models/monster_model.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/bitmap_font.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/responsive_ui_layout.dart';
import 'package:gunwave/views/game/ui/tiny_swords_sprites.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';

/// Shared sprite, bitmap-text, panel, and responsive layout helpers for menus.
abstract class RpgMenuScene extends PositionComponent
    with HasGameReference<FlameGame> {
  RpgMenuScene({
    required this.snapshot,
    required this.labels,
    required this.actions,
    required this.safeAreaInsets,
    required this.onNavigate,
    super.priority,
  });

  RpgMenuSnapshot snapshot;

  /// Applies data without unmounting loaded art or resetting interaction state.
  void applySnapshot(RpgMenuSnapshot value) {
    snapshot = value;
  }

  final RpgMenuLabels labels;
  final RpgMenuActions actions;
  final EdgeInsets safeAreaInsets;
  final ValueChanged<RpgMenuPage> onNavigate;

  late final UiBitmapFontRenderer font;
  late final UiBitmapFontRenderer lightFont;
  late final UiBitmapFontRenderer headingFont;
  late final UiBitmapFontRenderer accentFont;
  late final UiBitmapFontRenderer mutedFont;
  late final RectangleComponent backdrop;
  late final SpriteComponent background;
  late final RectangleComponent shade;
  late final Sprite panelSprite;
  late final Sprite woodSprite;
  late final Sprite bannerSprite;
  late ResponsiveUiLayout responsiveLayout;
  final Map<TextComponent<SpriteFontRenderer>, (double, double)>
  _textFontSizes = {};
  bool _sceneArtLoaded = false;
  bool _contentLoaded = false;

  Rect get contentBounds => responsiveLayout.contentBounds;
  double get uiScale => responsiveLayout.scale;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    size = game.size;
    responsiveLayout = ResponsiveUiLayout(
      viewportSize: size,
      safeAreaInsets: safeAreaInsets,
    );
    font = await UiBitmapFont.load(game.images, color: GameMenuStyle.inkColor);
    headingFont = font.withColor(GameMenuStyle.headingInkColor, tracking: 0.5);
    accentFont = font.withColor(GameMenuStyle.accentInkColor);
    mutedFont = font.withColor(GameMenuStyle.mutedInkColor);
    lightFont = await UiBitmapFont.load(
      game.images,
      color: GameMenuStyle.lightInkColor,
    );
    final backgroundImage = await game.images.load(
      _cachePath(game.images, GameMaps.forest.imagePath),
    );
    final paper = await TinySwordsSprites.panel(
      game.images,
      TinySwordsSprites.paper,
    );
    woodSprite = await TinySwordsSprites.panel(
      game.images,
      TinySwordsSprites.wood,
    );
    bannerSprite = await TinySwordsSprites.panel(
      game.images,
      TinySwordsSprites.banner,
    );
    backdrop = RectangleComponent(
      paint: Paint()..color = GameMenuStyle.backdropColor,
      priority: -110,
      anchor: Anchor.topLeft,
    );
    background = SpriteComponent(
      sprite: Sprite(backgroundImage),
      priority: -100,
      anchor: Anchor.topLeft,
    );
    shade = RectangleComponent(
      paint: Paint()..color = const Color(0x66080C12),
      priority: -90,
      anchor: Anchor.topLeft,
    );
    panelSprite = paper;
    addAll([backdrop, background, shade]);
    _sceneArtLoaded = true;
    await loadScene();
    _contentLoaded = true;
    if (size.x > 0 && size.y > 0) onGameResize(size);
  }

  Future<void> loadScene();

  void layoutScene();

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
    responsiveLayout = ResponsiveUiLayout(
      viewportSize: size,
      safeAreaInsets: safeAreaInsets,
    );
    if (!_sceneArtLoaded) return;
    backdrop.size = size;
    final imageSize = background.sprite!.srcSize;
    final scale =
        math.max(size.x / imageSize.x, size.y / imageSize.y) *
        GameMenuStyle.backgroundZoomScale;
    background.size = imageSize;
    background.scale = Vector2.all(scale);
    background.position = Vector2(
      (size.x - imageSize.x * scale) / 2 +
          imageSize.x *
              (0.5 - GameMenuStyle.backgroundMapContentCenterXRatio) *
              scale,
      (size.y - imageSize.y * scale) / 2,
    );
    shade.size = size;
    if (_contentLoaded) {
      _applyResponsiveTextScale();
      layoutScene();
    }
  }

  AssetPanelComponent addPanel(
    Vector2 panelSize, {
    Vector2? position,
    bool wood = false,
    bool banner = false,
  }) {
    final panel = AssetPanelComponent(
      sprite: wood
          ? woodSprite
          : banner
          ? bannerSprite
          : panelSprite,
      size: panelSize,
      position: position,
      borders: wood || banner
          ? NineSliceBorders.framedPanel
          : NineSliceBorders.carvedPanel,
    );
    add(panel);
    return panel;
  }

  TextComponent<SpriteFontRenderer> addText(
    String text, {
    double fontSize = AppTypography.bodyLargeSize,
    double minimumFontSize = AppTypography.minimumBitmapFontSize,
    Anchor anchor = Anchor.center,
    Vector2? position,
    bool light = false,
    bool muted = false,
    bool accent = false,
  }) {
    final paperSize = fontSize >= AppTypography.headlineSmallSize
        ? GameMenuStyle.paperHeadingSize
        : fontSize >= AppTypography.titleLargeSize
        ? GameMenuStyle.paperTitleSize
        : fontSize >= AppTypography.bodyLargeSize
        ? GameMenuStyle.paperBodySize
        : GameMenuStyle.paperMetadataSize;
    final renderer = light
        ? lightFont
        : muted
        ? mutedFont
        : accent
        ? accentFont
        : fontSize >= AppTypography.headlineSmallSize
        ? headingFont
        : fontSize >= AppTypography.titleLargeSize
        ? accentFont
        : font;
    final component = TextComponent<SpriteFontRenderer>(
      text: font.sanitize(text),
      textRenderer: renderer,
      anchor: anchor,
      position: position,
      scale: Vector2.all(
        AppTypography.bitmapScale(
          paperSize,
          responsiveScale: uiScale,
          minimumFontSize: minimumFontSize,
        ),
      ),
    );
    _textFontSizes[component] = (paperSize, minimumFontSize);
    add(component);
    return component;
  }

  Future<AssetButtonComponent> addButton(
    String text,
    VoidCallback onPressed, {
    VoidCallback? onDisabledPressed,
    required Vector2 buttonSize,
    Vector2? position,
    Anchor anchor = Anchor.center,
    GameButtonSize assetSize = GameButtonSize.medium,
    double? labelFontSize,
    bool enabled = true,
    bool selected = false,
  }) async {
    final component = await AssetButtonComponent.load(
      game.images,
      buttonSize: assetSize,
      size: buttonSize,
      hitAreaSize: Vector2.all(GameHudStyle.minimumTouchSize),
      position: position,
      anchor: anchor,
      enabled: enabled,
      selected: selected,
      label: text,
      labelRenderer: font,
      labelFontSize: labelFontSize,
      responsiveTextScale: uiScale,
      onPressed: onPressed,
      onDisabledPressed: onDisabledPressed,
    );
    add(component);
    return component;
  }

  Future<AssetButtonComponent> addRibbonButton(
    String text,
    VoidCallback onPressed, {
    required Vector2 buttonSize,
    Vector2? position,
    Anchor anchor = Anchor.center,
    RibbonButtonVariant variant = RibbonButtonVariant.blue,
    double? labelFontSize,
    bool enabled = true,
  }) async {
    // Ribbons are headings in the new pack; actions use actual button states.
    return addButton(
      text,
      onPressed,
      buttonSize: buttonSize,
      position: position,
      anchor: anchor,
      assetSize: variant == RibbonButtonVariant.red
          ? GameButtonSize.largeBoss
          : GameButtonSize.large,
      labelFontSize: labelFontSize,
      enabled: enabled,
    );
  }

  /// Returns the preferred scale so local width fitting can grow on rotation.
  double menuTextScale(TextComponent<SpriteFontRenderer> text) {
    final role = _textFontSizes[text];
    return role == null
        ? text.scale.x
        : AppTypography.bitmapScale(
            role.$1,
            responsiveScale: uiScale,
            minimumFontSize: role.$2,
          );
  }

  /// Fits text by reflowing at the readable floor before reducing its scale.
  void fitText(
    TextComponent<SpriteFontRenderer> text,
    String value,
    double width,
  ) {
    final preferred = menuTextScale(text);
    const minimum =
        AppTypography.minimumBitmapFontSize / AppTypography.bitmapFontBaseSize;
    text.text = font.sanitize(value);
    if (text.width * preferred <= width) {
      text.scale = Vector2.all(preferred);
      return;
    }
    final target = math.max(
      minimum,
      math.min(preferred, width / math.max(1, text.width)),
    );
    final words = value.split(' ');
    final lines = <String>[];
    var line = '';
    for (final word in words) {
      final candidate = line.isEmpty ? word : '$line $word';
      if (line.isNotEmpty &&
          text.textRenderer.format(candidate).metrics.width * target > width) {
        lines.add(line);
        line = word;
      } else {
        line = candidate;
      }
    }
    if (line.isNotEmpty) lines.add(line);
    text.text = font.sanitize(lines.join('\n'));
    text.scale = Vector2.all(target);
  }

  void _applyResponsiveTextScale() {
    for (final entry in _textFontSizes.entries) {
      final scale = AppTypography.bitmapScale(
        entry.value.$1,
        responsiveScale: uiScale,
        minimumFontSize: entry.value.$2,
      );
      entry.key.scale.setValues(scale, scale);
    }
    for (final button in children.whereType<AssetButtonComponent>()) {
      button.responsiveTextScale = uiScale;
    }
  }

  Future<SpriteAnimationComponent?> loadHeroPreview(
    CharacterModel? character, {
    required Vector2 size,
    Vector2? position,
  }) async {
    final asset = character?.character;
    if (asset == null) return null;
    final image = await game.images.load(_cachePath(game.images, asset.path));
    final preview = SpriteAnimationComponent(
      animation: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: GameMenuStyle.heroIdleFrameCount,
          stepTime: GameMenuStyle.previewFrameDuration,
          textureSize: Vector2.all(GameMenuStyle.spriteFrameSize),
          loop: true,
        ),
      ),
      size: size,
      position: position,
      anchor: Anchor.center,
    );
    add(preview);
    return preview;
  }

  Future<SpriteAnimationComponent?> loadMonsterPreview(
    MonsterModel? monster, {
    required Vector2 size,
    Vector2? position,
  }) async {
    final asset = monster?.monster;
    if (asset == null) return null;
    final image = await game.images.load(_cachePath(game.images, asset.path));
    final isBarrel = asset.isBarrel;
    final preview = SpriteAnimationComponent(
      animation: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: isBarrel ? 1 : GameMenuStyle.monsterIdleFrameCount,
          stepTime: GameMenuStyle.previewFrameDuration,
          textureSize: Vector2.all(
            isBarrel
                ? GameMonsters.barrelFrameSize
                : GameMenuStyle.spriteFrameSize,
          ),
          texturePosition: isBarrel
              ? Vector2(
                  0,
                  GameMonsters.barrelFrameSize * GameMonsters.barrelIdleRow,
                )
              : Vector2.zero(),
          loop: true,
        ),
      ),
      size: size,
      position: position,
      anchor: Anchor.center,
    );
    add(preview);
    return preview;
  }
}

String _cachePath(Images images, String assetPath) =>
    assetPath.startsWith(images.prefix)
    ? assetPath.substring(images.prefix.length)
    : assetPath;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/constants/game/game_button.dart';
import 'package:gunwave/data/constants/game/game_color.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/tiny_swords_sprites.dart';
import 'package:gunwave/views/game/ui/bitmap_font.dart';

import 'asset_panel_component.dart';

/// A nine-slice button with an independent minimum touch target.
class AssetButtonComponent extends PositionComponent
    with TapCallbacks, HoverCallbacks, HasVisibility {
  AssetButtonComponent({
    required Sprite normalSprite,
    Sprite? hoveredSprite,
    required Sprite pressedSprite,
    Sprite? disabledSprite,
    required Vector2 size,
    Vector2? hitAreaSize,
    bool enabled = true,
    String label = '',
    this.labelRenderer,
    double? labelFontSize,
    this.selected = false,
    this.selectionSprite,
    this.onPressed,
    this.onDisabledPressed,
    NineSliceBorders borders = NineSliceBorders.squareButton,
    super.position,
    super.anchor,
    super.priority,
    super.key,
  }) : _normal = _nineSlice(normalSprite, borders),
       _hovered = _nineSlice(hoveredSprite ?? normalSprite, borders),
       _pressed = _nineSlice(pressedSprite, borders),
       _disabled = disabledSprite == null
           ? null
           : _nineSlice(disabledSprite, borders),
       _hitAreaSize = _minimumHitArea(hitAreaSize ?? Vector2.zero()),
       _labelFontSizeOverride = labelFontSize,
       _buttonState = enabled
           ? GameButtonState.enabled
           : GameButtonState.disabled,
       super(size: size) {
    _setLabel(label);
    this.size.addListener(_layoutLabel);
  }

  final Sprite? selectionSprite;
  final NineTileBox _normal;
  final NineTileBox _hovered;
  final NineTileBox _pressed;
  final NineTileBox? _disabled;
  final Vector2 _hitAreaSize;
  final double? _labelFontSizeOverride;
  final SpriteFontRenderer? labelRenderer;
  final void Function()? onPressed;
  final void Function()? onDisabledPressed;
  double _responsiveTextScale = 1;

  GameButtonState _buttonState;
  bool _isPressed = false;
  bool _isDisabledPressed = false;
  bool _isHovered = false;
  final Paint _renderPaint = Paint()..filterQuality = FilterQuality.none;
  final Paint _cursorPaint = Paint()..filterQuality = FilterQuality.none;
  bool selected;
  bool focused = false;
  TextComponent<SpriteFontRenderer>? _label;
  String _labelText = '';
  final Vector2 _labelOffset = Vector2.zero();

  bool get enabled => _buttonState != GameButtonState.disabled;

  double get labelFontSize =>
      _labelFontSizeOverride ?? _labelSizeForHeight(height);

  set enabled(bool value) {
    _buttonState = value ? GameButtonState.enabled : GameButtonState.disabled;
    if (!value) {
      _isPressed = false;
      _isHovered = false;
    }
  }

  String get label => _labelText;

  set label(String value) => _setLabel(value);

  double get responsiveTextScale => _responsiveTextScale;

  set responsiveTextScale(double value) {
    _responsiveTextScale = math.max(value, GameHudStyle.minimumButtonTextScale);
    _updateLabelScale();
  }

  Vector2 get labelOffset => _labelOffset.clone();

  set labelOffset(Vector2 value) {
    _labelOffset.setFrom(value);
    _updateLabelPosition();
  }

  /// Returns the drawn sprite state; the caller may resize [size] freely.
  GameButtonState get visualState {
    if (!enabled) return GameButtonState.disabled;
    if (_isPressed) return GameButtonState.pressed;
    if (_isHovered || selected || focused) return GameButtonState.hovered;
    return GameButtonState.enabled;
  }

  void _layoutLabel() {
    _updateLabelPosition();
    _updateLabelScale();
  }

  @override
  bool containsLocalPoint(Vector2 point) {
    if (!isVisible) return false;
    final hitWidth = math.max(width, _hitAreaSize.x);
    final hitHeight = math.max(height, _hitAreaSize.y);
    return Rect.fromLTWH(
      (width - hitWidth) / 2,
      (height - hitHeight) / 2,
      hitWidth,
      hitHeight,
    ).contains(Offset(point.x, point.y));
  }

  @override
  void render(Canvas canvas) {
    final nineTileBox = switch (visualState) {
      GameButtonState.enabled => _normal,
      GameButtonState.hovered => _hovered,
      GameButtonState.pressed => _pressed,
      GameButtonState.disabled => _disabled ?? _normal,
    };
    _renderPaint.colorFilter = !enabled
        // The new pack has no disabled sprites; tint the real regular state.
        ? const ColorFilter.mode(GameColors.uiDisabled, BlendMode.modulate)
        : null;
    nineTileBox.drawRect(canvas, size.toRect(), _renderPaint);
    final cursor = selectionSprite;
    if (((enabled && (_isHovered || focused)) || selected) && cursor != null) {
      // Cursor_04 contains four 32px corner brackets on a 128px canvas.
      const sourceCorner = 32.0;
      const sourceFar = 96.0;
      final edge = math.min(16.0, math.min(width, height) / 2);
      for (var row = 0; row < 2; row++) {
        for (var column = 0; column < 2; column++) {
          canvas.drawImageRect(
            cursor.image,
            Rect.fromLTWH(
              column * sourceFar,
              row * sourceFar,
              sourceCorner,
              sourceCorner,
            ),
            Rect.fromLTWH(
              column == 0 ? 0 : width - edge,
              row == 0 ? 0 : height - edge,
              edge,
              edge,
            ),
            _cursorPaint,
          );
        }
      }
    }
  }

  /// Cancels a pending activation when a parent starts scrolling.
  void cancelPress() {
    _isPressed = false;
    _isDisabledPressed = false;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!isVisible) return;
    if (enabled) {
      _isPressed = true;
    } else if (onDisabledPressed != null) {
      _isDisabledPressed = true;
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    final shouldActivate = enabled && isVisible && _isPressed;
    final shouldNotifyDisabled = !enabled && isVisible && _isDisabledPressed;
    _isPressed = false;
    _isDisabledPressed = false;
    if (shouldActivate) {
      onPressed?.call();
    } else if (shouldNotifyDisabled) {
      onDisabledPressed?.call();
    }
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    _isPressed = false;
    _isDisabledPressed = false;
  }

  @override
  void onHoverEnter() {
    if (enabled) _isHovered = true;
  }

  @override
  void onHoverExit() {
    _isHovered = false;
  }

  void _setLabel(String value) {
    _labelText = value;
    final currentLabel = _label;
    if (currentLabel != null) {
      currentLabel.text = value;
      _updateLabelScale();
      return;
    }
    if (value.isEmpty) return;
    final renderer = labelRenderer;
    if (renderer == null) {
      throw StateError(
        'A sprite font renderer is required for a button label.',
      );
    }
    _label = TextComponent<SpriteFontRenderer>(
      text: value,
      textRenderer: renderer,
      anchor: Anchor.center,
    );
    add(_label!);
    _updateLabelPosition();
    _updateLabelScale();
  }

  void _updateLabelPosition() {
    final label = _label;
    if (label == null) return;
    label.position.setValues(
      width / 2 + _labelOffset.x,
      height / 2 +
          GameHudStyle.buttonLabelOpticalOffsetForHeight(height) +
          _labelOffset.y,
    );
  }

  void _updateLabelScale() {
    final label = _label;
    if (label == null) return;

    final preferredScale = AppTypography.bitmapScale(
      labelFontSize,
      responsiveScale: _responsiveTextScale,
      minimumFontSize: GameHudStyle.minimumButtonLabelSize,
    );
    final insetX = math.min(
      GameHudStyle.buttonLabelHorizontalInset,
      width * GameHudStyle.buttonLabelInsetRatio,
    );
    final insetY = math.min(
      GameHudStyle.buttonLabelVerticalInset,
      height * GameHudStyle.buttonLabelInsetRatio,
    );
    final availableWidth = math.max(0.0, width - insetX * 2);
    // Account for the optical offset and shadow inside the button face.
    final availableHeight = math.max(
      0.0,
      height -
          insetY * 2 -
          GameHudStyle.buttonLabelOpticalOffsetForHeight(height).abs() * 2,
    );
    label.text = _labelText;
    final renderer = labelRenderer;
    const minimumScale =
        GameHudStyle.minimumButtonLabelSize / AppTypography.bitmapFontBaseSize;
    if (renderer is UiBitmapFontRenderer &&
        label.width * minimumScale > availableWidth) {
      label.text = renderer.wrap(_labelText, availableWidth / minimumScale);
    }
    final widthFit = label.width == 0
        ? preferredScale
        : availableWidth / label.width;
    final heightFit = label.height == 0
        ? preferredScale
        : availableHeight / label.height;
    // Fitting wins over the preferred minimum: narrow localized labels must
    // never spill onto the frame.
    final scale = math.max(
      0.0,
      math.min(preferredScale, math.min(widthFit, heightFit)),
    );
    label.scale.setValues(scale, scale);
  }

  static double _labelSizeForHeight(double height) {
    if (height <= GameHudStyle.compactButtonLabelMaxHeight) {
      return GameHudStyle.compactButtonLabelSize;
    }
    if (height >= GameHudStyle.prominentButtonLabelMinHeight) {
      return GameHudStyle.prominentButtonLabelSize;
    }
    return GameHudStyle.standardButtonLabelSize;
  }

  static NineTileBox _nineSlice(Sprite sprite, NineSliceBorders borders) =>
      NineTileBox.withGrid(
        sprite,
        leftWidth: borders.left,
        topHeight: borders.top,
        rightWidth: borders.right,
        bottomHeight: borders.bottom,
      );

  static Vector2 _minimumHitArea(Vector2 requested) => Vector2(
    math.max(GameHudStyle.minimumTouchSize, requested.x),
    math.max(GameHudStyle.minimumTouchSize, requested.y),
  );

  /// Loads the selected state sprites from the project's generated asset catalog.
  static Future<AssetButtonComponent> load(
    Images images, {
    required GameButtonSize buttonSize,
    required Vector2 size,
    Vector2? position,
    Anchor? anchor,
    Vector2? hitAreaSize,
    bool enabled = true,
    bool selected = false,
    String label = '',
    SpriteFontRenderer? labelRenderer,
    double? labelFontSize,
    double responsiveTextScale = 1,
    NineSliceBorders? borders,
    void Function()? onPressed,
    void Function()? onDisabledPressed,
  }) async {
    final red = buttonSize == GameButtonSize.largeBoss;
    final normal = await TinySwordsSprites.button(
      images,
      red: red,
      pressed: false,
    );
    final pressed = await TinySwordsSprites.button(
      images,
      red: red,
      pressed: true,
    );
    const cursorPath = TinySwordsSprites.selection;
    final cursorKey = cursorPath.startsWith(images.prefix)
        ? cursorPath.substring(images.prefix.length)
        : cursorPath;
    final cursor = Sprite(await images.load(cursorKey));
    final component = AssetButtonComponent(
      normalSprite: normal,
      hoveredSprite: normal,
      pressedSprite: pressed,
      disabledSprite: normal,
      selectionSprite: cursor,
      size: size,
      position: position,
      anchor: anchor,
      hitAreaSize: hitAreaSize,
      enabled: enabled,
      selected: selected,
      label: label,
      labelRenderer: labelRenderer is UiBitmapFontRenderer
          ? labelRenderer.withColor(
              GameColors.buttonInk,
              shadow: GameColors.buttonInkShadow,
            )
          : labelRenderer,
      labelFontSize: labelFontSize,
      borders: borders ?? NineSliceBorders.paperPanel,
      onPressed: onPressed,
      onDisabledPressed: onDisabledPressed,
    );
    component.responsiveTextScale = responsiveTextScale;
    return component;
  }
}

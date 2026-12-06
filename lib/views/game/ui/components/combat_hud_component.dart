import 'dart:math' as math;
import 'dart:ui';

import 'package:gunwave/views/game/combat/status_effect.dart';
import 'package:gunwave/views/game/ui/components/status_effect_strip_component.dart';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:gunwave/data/constants/game/game_button.dart';
import 'package:gunwave/data/constants/game/game_color.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/data/constants/game/game_ui.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';
import 'package:gunwave/views/game/ui/bitmap_font.dart';
import 'package:gunwave/views/game/ui/campaign_ui_labels.dart';
import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/components/asset_progress_bar_component.dart';
import 'package:gunwave/views/game/ui/responsive_ui_layout.dart';
import 'package:gunwave/views/game/ui/tiny_swords_sprites.dart';

/// Read-only combat values displayed by the campaign HUD.
class CombatHudSnapshot {
  const CombatHudSnapshot({
    required this.playerHealth,
    required this.playerMaxHealth,
    required this.abilityAvailable,
    required this.abilityStatus,
    this.abilityStyle,
    this.playerEffects = const [],
    this.abilityCooldownSeconds = 0,
    this.abilityActiveSeconds = 0,
    this.reduceMotion = false,
    this.abilityCharges,
    this.abilityName = '',
    this.abilityCooldownProgress = 0,
    this.abilityActive = false,
  });

  final List<ActiveStatusEffect> playerEffects;
  final int abilityCooldownSeconds;
  final int abilityActiveSeconds;
  final bool reduceMotion;
  final int? abilityCharges;
  final String abilityName;
  final int playerHealth;
  final int playerMaxHealth;
  final bool abilityAvailable;
  final String abilityStatus;
  final AbilityVisualStyle? abilityStyle;
  final double abilityCooldownProgress;
  final bool abilityActive;
}

/// Asset-rendered campaign combat HUD. It only displays snapshots and forwards
/// player actions to its owner.
class CombatHudComponent extends PositionComponent {
  CombatHudComponent._(
    CampaignUiLabels labels,
    EdgeInsets safeAreaInsets, {
    required AssetPanelComponent healthPanel,
    required AssetPanelComponent noticePanel,
    required TextComponent<SpriteFontRenderer> healthText,
    required AssetProgressBarComponent healthBar,
    required TextComponent<SpriteFontRenderer> noticeText,
    required AssetButtonComponent pauseButton,
    required AssetButtonComponent abilityButton,
    required this._abilityBadge,
    required this.effectStrip,
    required this.abilityCountdown,
    required this.abilityCharges,
    required TextComponent<SpriteFontRenderer> abilityStatus,
    required TextComponent<SpriteFontRenderer> keyboardGuide,
  }) : _labels = labels,
       _safeAreaInsets = safeAreaInsets,
       _healthPanel = healthPanel,
       _noticePanel = noticePanel,
       _healthText = healthText,
       _healthBar = healthBar,
       _noticeText = noticeText,
       _pauseButton = pauseButton,
       _abilityButton = abilityButton,
       _abilityStatus = abilityStatus,
       _keyboardGuide = keyboardGuide,
       super(priority: 20) {
    addAll([
      healthPanel,
      noticePanel,
      healthText,
      healthBar,
      noticeText,
      pauseButton,
      abilityButton,
      abilityStatus,
      keyboardGuide,
      effectStrip,
    ]);
  }

  static const double _healthPanelWidth = 240;
  static const double _healthPanelHeight = 64;
  static const double _healthTextInset = 12;
  static const double _healthTextTopInset = 7;
  static const double _healthBarInset = 14;
  static const double _healthBarTopInset = 34;
  static const double _healthBarHeight = GameHudStyle.healthHeight;
  static const double _effectStripHeight =
      StatusEffectStripComponent.cellHeight;
  static const double _noticeTopInset = GameHudStyle.gap * 2;
  static const double _noticePanelWidth = 320;
  static const double _noticePanelHeight = 54;
  static const double _noticeDurationSeconds = 4;
  static const double _abilityButtonWidth = 72;
  static const double _abilityButtonHeight = 72;
  static const double _abilityStatusGap = 4;
  static const double _pauseButtonSize = 56;
  static const double _abilityBadgeSize = 36;

  final StatusEffectStripComponent effectStrip;
  final TextComponent<SpriteFontRenderer> abilityCountdown;
  final TextComponent<SpriteFontRenderer> abilityCharges;
  final CampaignUiLabels _labels;
  EdgeInsets _safeAreaInsets;
  final AssetPanelComponent _healthPanel;
  final AssetPanelComponent _noticePanel;
  final TextComponent<SpriteFontRenderer> _healthText;
  final AssetProgressBarComponent _healthBar;
  final TextComponent<SpriteFontRenderer> _noticeText;
  final AssetButtonComponent _pauseButton;
  final AssetButtonComponent _abilityButton;
  final AbilityBadgeComponent? _abilityBadge;
  final TextComponent<SpriteFontRenderer> _abilityStatus;
  final TextComponent<SpriteFontRenderer> _keyboardGuide;

  /// Loads all local UI art and the bitmap font before adding the HUD.
  static Future<CombatHudComponent> load(
    Images images, {
    required CampaignUiLabels labels,
    required EdgeInsets safeAreaInsets,
    required bool showAbility,
    required bool showKeyboardGuide,
    AbilityVisualStyle? abilityStyle,
    required VoidCallback onPause,
    required VoidCallback onActivateAbility,
  }) async {
    final font = await UiBitmapFont.load(images, color: GameColors.paperInk);
    final panelSprite = await TinySwordsSprites.panel(
      images,
      TinySwordsSprites.paper,
    );
    final smallBarBase = await _loadSprite(
      images,
      GameUiAssets.smallBarBase.path,
    );
    final smallBarFill = await _loadSprite(
      images,
      GameUiAssets.smallBarFill.path,
    );
    final healthPanel = AssetPanelComponent(
      sprite: panelSprite,
      size: Vector2(_healthPanelWidth, _healthPanelHeight),
    );
    final noticePanel = AssetPanelComponent(
      sprite: panelSprite,
      size: Vector2(_noticePanelWidth, _noticePanelHeight),
    )..isVisible = false;
    final healthText = TextComponent<SpriteFontRenderer>(
      text: labels.health,
      textRenderer: font.withColor(GameColors.accentInk),
    );
    final healthBar = AssetProgressBarComponent(
      frameSprite: _cropSprite(smallBarBase, GameUiAssets.smallBarFrameCrop),
      fillSprite: _cropSprite(smallBarFill, GameUiAssets.smallBarFillCrop),
      capWidth: GameUiAssets.smallBarCapWidth,
      fillTint: GameHudStyle.healthFill,
      showDamageTrail: true,
      size: Vector2(_healthPanelWidth - _healthBarInset * 2, _healthBarHeight),
    );
    final noticeText = TextComponent<SpriteFontRenderer>(
      text: '',
      textRenderer: font.withColor(GameColors.accentInk),
      anchor: Anchor.center,
    );
    final pauseButton = await AssetButtonComponent.load(
      images,
      buttonSize: GameButtonSize.small,
      size: Vector2(_pauseButtonSize, _pauseButtonSize),
      label: '||',
      labelRenderer: font,
      onPressed: onPause,
    );
    final abilityButton =
        await AssetButtonComponent.load(
            images,
            buttonSize: GameButtonSize.medium,
            size: Vector2(_abilityButtonWidth, _abilityButtonHeight),
            label: showKeyboardGuide ? 'K' : '',
            labelRenderer: font,
            onPressed: onActivateAbility,
          )
          ..isVisible = showAbility
          ..enabled = showAbility;
    final abilityBadge = showAbility
        ? AbilityBadgeComponent(
            style: abilityStyle,
            size: Vector2.all(GameHudStyle.abilityBadgeSize),
            anchor: Anchor.center,
          )
        : null;
    if (abilityBadge != null) {
      abilityButton.add(abilityBadge);
    }
    final countdown = TextComponent<SpriteFontRenderer>(
      text: '',
      textRenderer: font.withColor(
        GameColors.uiText,
        shadow: GameColors.uiTextShadow,
      ),
      scale: Vector2.all(GameHudStyle.abilityCountdownTextScale),
      anchor: Anchor.center,
      priority: 5,
    );
    final charges = TextComponent<SpriteFontRenderer>(
      text: '',
      textRenderer: font.withColor(
        GameColors.uiText,
        shadow: GameColors.uiTextShadow,
      ),
      anchor: Anchor.bottomRight,
      priority: 6,
    );
    abilityButton.addAll([countdown, charges]);
    final abilityStatus = TextComponent<SpriteFontRenderer>(
      text: showAbility ? labels.ready : '',
      textRenderer: font,
      anchor: Anchor.bottomCenter,
    );
    final keyboardGuide = TextComponent<SpriteFontRenderer>(
      text: showKeyboardGuide
          ? showAbility
                ? labels.keyboardAbilityGuide
                : labels.keyboardGuide
          : '',
      textRenderer: font.withColor(
        GameColors.uiText,
        shadow: GameColors.uiTextShadow,
      ),
      anchor: Anchor.center,
    );

    return CombatHudComponent._(
      labels,
      safeAreaInsets,
      healthPanel: healthPanel,
      noticePanel: noticePanel,
      healthText: healthText,
      healthBar: healthBar,
      noticeText: noticeText,
      pauseButton: pauseButton,
      abilityButton: abilityButton,
      abilityBadge: abilityBadge,
      effectStrip: StatusEffectStripComponent(font),
      abilityCountdown: countdown,
      abilityCharges: charges,
      abilityStatus: abilityStatus,
      keyboardGuide: keyboardGuide,
    );
  }

  CombatHudSnapshot? _snapshot;
  double _noticeRemaining = 0;
  final Vector2 _noticeBasePosition = Vector2.zero();
  double _noticeRevealProgress = 1;
  bool? _previousAbilityAvailable;
  double _healthHitAccentRemaining = 0;

  bool get isHealthHitAccentActive => _healthHitAccentRemaining > 0;

  /// Shows a short localized game notice in the Flame HUD.
  void showNotice(String message) {
    _noticeText.text = message;
    final isVisible = message.isNotEmpty;
    _noticeRemaining = isVisible ? _noticeDurationSeconds : 0;
    _noticePanel.isVisible = isVisible;
    _noticeRevealProgress = isVisible ? 0 : 1;
    _applyNoticeReveal();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!dt.isFinite || dt <= 0) return;
    if (_healthHitAccentRemaining > 0) {
      _healthHitAccentRemaining = math
          .max(0, _healthHitAccentRemaining - dt)
          .toDouble();
      if (_healthHitAccentRemaining == 0) {
        _healthPanel.paint.colorFilter = null;
      }
    }
    if (!_noticePanel.isVisible) return;
    if (_noticeRevealProgress < 1) {
      _noticeRevealProgress = math.min(
        1,
        _noticeRevealProgress + dt / GameHudStyle.noticeRevealDuration,
      );
      _applyNoticeReveal();
    }
    _noticeRemaining = math.max(0, _noticeRemaining - dt).toDouble();
    if (_noticeRemaining == 0) {
      _noticePanel.isVisible = false;
      _noticeText.text = '';
      _noticeRevealProgress = 1;
      _applyNoticeReveal();
    }
  }

  /// Applies current combat values without owning or mutating game state.
  void updateSnapshot(CombatHudSnapshot snapshot) {
    final previous = _snapshot;
    final hadEffects = previous?.playerEffects.isNotEmpty ?? false;
    if (previous != null && snapshot.playerHealth < previous.playerHealth) {
      _healthHitAccentRemaining = GameHudStyle.damageReactionDuration;
      _healthPanel.paint.colorFilter = const ColorFilter.mode(
        GameHudStyle.healthFrameHitTint,
        BlendMode.modulate,
      );
    }
    _snapshot = snapshot;
    effectStrip.setEffects(snapshot.playerEffects);
    if (previous?.abilityCooldownSeconds != snapshot.abilityCooldownSeconds) {
      abilityCountdown.text = snapshot.abilityCooldownSeconds > 0
          ? '${snapshot.abilityCooldownSeconds}s'
          : '';
    }
    if (previous == null ||
        previous.abilityCharges != snapshot.abilityCharges ||
        previous.abilityActiveSeconds != snapshot.abilityActiveSeconds) {
      abilityCharges.text = snapshot.abilityCharges != null
          ? (snapshot.abilityActiveSeconds > 0
                ? 'x${snapshot.abilityCharges} ${snapshot.abilityActiveSeconds}s'
                : 'x${snapshot.abilityCharges}')
          : snapshot.abilityActiveSeconds > 0
          ? '${snapshot.abilityActiveSeconds}s'
          : '';
    }
    if (previous?.playerHealth != snapshot.playerHealth ||
        previous?.playerMaxHealth != snapshot.playerMaxHealth) {
      _healthText.text =
          '${_labels.health} ${snapshot.playerHealth}/${snapshot.playerMaxHealth}';
      _healthBar.value = snapshot.playerMaxHealth <= 0
          ? 0
          : snapshot.playerHealth / snapshot.playerMaxHealth;
    }
    final badge = _abilityBadge;
    if (badge != null) {
      if (snapshot.abilityStyle != null || badge.style == null) {
        badge.style = snapshot.abilityStyle;
      }
      badge.setState(
        enabled: snapshot.abilityAvailable,
        active: snapshot.abilityActive,
        cooldownProgress: snapshot.abilityCooldownProgress,
      );
      if (!snapshot.reduceMotion &&
          _previousAbilityAvailable == false &&
          snapshot.abilityAvailable) {
        badge.pulse();
      }
    }
    _previousAbilityAvailable = snapshot.abilityAvailable;
    _abilityButton
      ..enabled = snapshot.abilityAvailable
      ..selected = snapshot.abilityActive;
    final blocked =
        !snapshot.abilityAvailable &&
        snapshot.abilityCooldownSeconds == 0 &&
        !snapshot.abilityActive;
    _abilityStatus.text = !_abilityButton.isVisible
        ? ''
        : blocked
        ? (snapshot.abilityName.isEmpty
              ? _labels.abilityBlocked
              : '${snapshot.abilityName} (${_labels.abilityBlocked})')
        : (snapshot.abilityName.isEmpty
              ? snapshot.abilityStatus
              : snapshot.abilityName);
    if (hadEffects != snapshot.playerEffects.isNotEmpty &&
        size.x > 0 &&
        size.y > 0) {
      _layout(size);
    }
  }

  CombatHudSnapshot? get snapshot => _snapshot;

  void updateSafeAreaInsets(EdgeInsets value) {
    if (value == _safeAreaInsets) return;
    _safeAreaInsets = value;
    if (size.x > 0 && size.y > 0) onGameResize(size.clone());
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
    _layout(size);
  }

  void _layout(Vector2 gameSize) {
    final layout = ResponsiveUiLayout(
      viewportSize: gameSize,
      safeAreaInsets: _safeAreaInsets,
    );
    final bounds = layout.contentBounds;
    const requiredWidth =
        _healthPanelWidth +
        _pauseButtonSize +
        GameHudStyle.gap +
        GameHudStyle.edge * 2;
    final widthScale = bounds.width / requiredWidth;
    final preferredScale = math.max(
      layout.scale,
      GameHudStyle.minimumGameplayUiScale,
    );
    final widthLimitedScale = math.min(preferredScale, widthScale);
    final hasEffects = _snapshot?.playerEffects.isNotEmpty ?? false;
    final previewEdge = GameHudStyle.edge * widthLimitedScale;
    final previewLeft = bounds.left + previewEdge;
    final previewRight = bounds.right - previewEdge;
    final previewPauseLeft =
        previewRight - _pauseButtonSize * widthLimitedScale;
    final previewStripLeft =
        previewLeft +
        (_healthPanelWidth + GameHudStyle.gap) * widthLimitedScale;
    final previewStripRight =
        previewPauseLeft - GameHudStyle.gap * widthLimitedScale;
    final effectsNeedSecondRow =
        hasEffects &&
        previewStripRight - previewStripLeft <
            StatusEffectStripComponent.cellWidth * widthLimitedScale;
    final requiredHeight =
        GameHudStyle.edge +
        _healthPanelHeight +
        (effectsNeedSecondRow ? _effectStripHeight + GameHudStyle.gap : 0) +
        GameHudStyle.touchControlGap +
        _abilityButtonHeight +
        _abilityStatusGap +
        AppTypography.labelLargeSize;
    final heightScale =
        math.max(
          0,
          bounds.height - GameHudStyle.touchEdge - GameHudStyle.touchAttackSize,
        ) /
        requiredHeight;
    final scale = math.min(widthLimitedScale, heightScale);
    if (!scale.isFinite || scale <= 0) return;
    _pauseButton.responsiveTextScale = scale;
    _abilityButton.responsiveTextScale = scale;
    final edge = GameHudStyle.edge * scale;
    final top = bounds.top + edge;
    final left = bounds.left + edge;
    final right = bounds.right - edge;

    _healthPanel
      ..size.setValues(_healthPanelWidth * scale, _healthPanelHeight * scale)
      ..position.setValues(left, top);
    _healthText
      ..position.setValues(
        left + _healthTextInset * scale,
        top + _healthTextTopInset * scale,
      )
      ..scale.setValues(
        AppTypography.bitmapScale(
          AppTypography.bodyLargeSize,
          responsiveScale: scale,
        ),
        AppTypography.bitmapScale(
          AppTypography.bodyLargeSize,
          responsiveScale: scale,
        ),
      );
    _healthBar
      ..size.setValues(
        (_healthPanelWidth - _healthBarInset * 2) * scale,
        _healthBarHeight * scale,
      )
      ..position.setValues(
        left + _healthBarInset * scale,
        top + _healthBarTopInset * scale,
      );

    final pauseLeft = right - _pauseButtonSize * scale;
    final stripLeft = left + (_healthPanelWidth + GameHudStyle.gap) * scale;
    final stripRight = pauseLeft - GameHudStyle.gap * scale;
    final stripWidth = math.max(0.0, stripRight - stripLeft);
    final effectsBelowHealth =
        hasEffects && stripWidth < StatusEffectStripComponent.cellWidth * scale;
    effectStrip
      ..scale = Vector2.all(scale)
      ..position = effectsBelowHealth
          ? Vector2(left, top + (_healthPanelHeight + GameHudStyle.gap) * scale)
          : Vector2(
              stripLeft,
              top + (_healthPanelHeight - _effectStripHeight) * scale / 2,
            )
      ..size = Vector2(
        effectsBelowHealth ? _healthPanelWidth : stripWidth / scale,
        _effectStripHeight,
      );
    effectStrip.setEffects(_snapshot?.playerEffects ?? const []);
    _pauseButton
      ..size = Vector2(_pauseButtonSize * scale, _pauseButtonSize * scale)
      ..position.setValues(pauseLeft, top);

    final noticeWidth = math.min(
      _noticePanelWidth * scale,
      bounds.width - edge * 2,
    );
    final noticeLeft = (bounds.left + bounds.right - noticeWidth) / 2;
    final effectsBottom = effectsBelowHealth
        ? _effectStripHeight + GameHudStyle.gap
        : 0.0;
    final noticeTop =
        top +
        (_healthPanelHeight + effectsBottom) * scale +
        _noticeTopInset * scale;
    _noticePanel
      ..size.setValues(noticeWidth, _noticePanelHeight * scale)
      ..position.setValues(noticeLeft, noticeTop);
    _noticeBasePosition.setValues(noticeLeft, noticeTop);
    _noticeText
      ..position.setValues(
        noticeLeft + noticeWidth / 2,
        noticeTop + _noticePanelHeight * scale / 2,
      )
      ..scale.setValues(
        AppTypography.bitmapScale(
          AppTypography.bodyLargeSize,
          responsiveScale: scale,
        ),
        AppTypography.bitmapScale(
          AppTypography.bodyLargeSize,
          responsiveScale: scale,
        ),
      );
    _applyNoticeReveal();

    final abilityWidth = _abilityButtonWidth * scale;
    final abilityHeight = _abilityButtonHeight * scale;
    final abilityX = bounds.right - GameHudStyle.touchEdge - abilityWidth;
    final abilityY =
        bounds.bottom -
        GameHudStyle.touchEdge -
        GameHudStyle.touchAttackSize -
        GameHudStyle.touchControlGap * scale -
        abilityHeight;
    _abilityButton
      ..size = Vector2(abilityWidth, abilityHeight)
      ..position.setValues(abilityX, abilityY);
    _abilityButton.labelOffset = Vector2(-abilityWidth / 3, abilityHeight / 3);
    abilityCountdown.position = Vector2(abilityWidth / 2, abilityHeight / 2);
    abilityCharges.position = Vector2(abilityWidth - 4, abilityHeight - 4);
    final badge = _abilityBadge;
    if (badge != null) {
      final badgeSize = _abilityBadgeSize * scale;
      badge
        ..size = Vector2.all(badgeSize)
        ..position.setValues(abilityWidth / 2, abilityHeight / 2);
    }
    _abilityStatus
      ..position.setValues(
        abilityX + abilityWidth / 2,
        abilityY - _abilityStatusGap * scale,
      )
      ..scale.setValues(
        AppTypography.bitmapScale(
          AppTypography.labelLargeSize,
          responsiveScale: scale,
        ),
        AppTypography.bitmapScale(
          AppTypography.labelLargeSize,
          responsiveScale: scale,
        ),
      );
    _keyboardGuide
      ..position.setValues(
        (bounds.left + bounds.right) / 2,
        bounds.bottom - 22 * scale,
      )
      ..scale.setValues(
        AppTypography.bitmapScale(
          AppTypography.labelLargeSize,
          responsiveScale: scale,
        ),
        AppTypography.bitmapScale(
          AppTypography.labelLargeSize,
          responsiveScale: scale,
        ),
      );
  }

  static Future<Sprite> _loadSprite(Images images, String path) async {
    final cachePath = path.startsWith(images.prefix)
        ? path.substring(images.prefix.length)
        : path;
    return Sprite(await images.load(cachePath));
  }

  static Sprite _cropSprite(Sprite sprite, Rect crop) => Sprite(
    sprite.image,
    srcPosition: Vector2(crop.left, crop.top),
    srcSize: Vector2(crop.width, crop.height),
  );

  void _applyNoticeReveal() {
    final progress = _noticeRevealProgress.clamp(0.0, 1.0).toDouble();
    final eased = 1 - math.pow(1 - progress, 3).toDouble();
    final offset = GameHudStyle.noticeRevealOffset * (1 - eased);
    _noticePanel.position.setValues(
      _noticeBasePosition.x - offset,
      _noticeBasePosition.y,
    );
    _noticeText.position.setValues(
      _noticeBasePosition.x + _noticePanel.width / 2 - offset,
      _noticeBasePosition.y + _noticePanel.height / 2,
    );
  }
}

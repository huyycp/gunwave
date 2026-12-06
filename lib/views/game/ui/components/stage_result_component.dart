import 'dart:ui';
import 'dart:math' as math;

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:gunwave/data/constants/game/game_button.dart';
import 'package:gunwave/data/constants/game/game_color.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/bitmap_font.dart';
import 'package:gunwave/views/game/ui/campaign_ui_labels.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/game/ui/components/tap_shield_component.dart';
import 'package:gunwave/views/game/ui/responsive_ui_layout.dart';
import 'package:gunwave/views/game/ui/tiny_swords_sprites.dart';

/// Asset-rendered stage outcome. Reward application stays in the host/domain.
class StageResultComponent extends PositionComponent {
  StageResultComponent._({
    required this.isSuccess,
    required this.rewardLines,
    required this.progressMessage,
    required this.onContinue,
    required this.safeAreaInsets,
    required RectangleComponent backdrop,
    required TapShieldComponent inputShield,
    required AssetPanelComponent panel,
    required PixelRewardCardComponent rewardCard,
    required TinySwordsRewardIconComponent rewardIcon,
    required TextComponent<SpriteFontRenderer> title,
    required TextComponent<SpriteFontRenderer> rewardsHeader,
    required TextComponent<SpriteFontRenderer> progressNote,
    required List<TextComponent<SpriteFontRenderer>> rewardTexts,
    required AssetButtonComponent retryButton,
    required AssetButtonComponent continueButton,
    required AssetButtonComponent campaignButton,
  }) : _backdrop = backdrop,
       _inputShield = inputShield,
       _panel = panel,
       _rewardCard = rewardCard,
       _rewardIcon = rewardIcon,
       _title = title,
       _rewardsHeader = rewardsHeader,
       _progressNote = progressNote,
       _rewardTexts = rewardTexts,
       _retryButton = retryButton,
       _continueButton = continueButton,
       _campaignButton = campaignButton,
       super(priority: 110) {
    addAll([
      backdrop,
      inputShield,
      panel,
      rewardCard,
      rewardIcon,
      title,
      rewardsHeader,
      progressNote,
      ...rewardTexts,
      retryButton,
      continueButton,
      campaignButton,
    ]);
  }

  static const double _panelWidth = 520;
  static const double _panelHeightWithRewards = 220;
  static const double _panelHeightWithProgress = 220;
  static const double _panelHeightForBadgeOnly = 188;
  static const double _panelHeightForFailure = 150;
  static const double _panelHeightForFailureNote = 172;
  static const double _extraPanelHeightPerReward = 22;
  static const double _buttonWidth = 148;
  static const double _buttonHeight = 62;
  static const double _buttonGap = 8;
  static const double _buttonSidePadding = 18;
  static const double _buttonFooterInset = 14;
  static const double _titleTopInset = 42;
  static const double _rewardIconSize = 28;
  static const double _rewardIconHeaderGap = 8;
  static const double _rewardCardSideInset = 48;
  static const double _rewardCardTopInset = 80;
  static const double _rewardCardBelowNoteTopInset = 144;
  static const double _rewardCardHeight = 60;
  static const double _extraRewardCardHeightPerLine = 18;
  static const double _rewardHeaderTopInset = 16;
  static const double _rewardFirstLineTopInset = 36;
  static const double _rewardLineGap = 18;
  static const double _progressMaxWidthInset = 32;
  static const double _successNoteTopWithRewards = 123;
  static const double _successNoteTop = 120;
  static const double _failureNoteTop = 68;

  final bool isSuccess;
  final List<String> rewardLines;
  final String? progressMessage;
  final VoidCallback? onContinue;
  EdgeInsets safeAreaInsets;
  final RectangleComponent _backdrop;
  final TapShieldComponent _inputShield;
  final AssetPanelComponent _panel;
  final PixelRewardCardComponent _rewardCard;
  final TinySwordsRewardIconComponent _rewardIcon;
  final TextComponent<SpriteFontRenderer> _title;
  final TextComponent<SpriteFontRenderer> _rewardsHeader;
  final TextComponent<SpriteFontRenderer> _progressNote;
  final List<TextComponent<SpriteFontRenderer>> _rewardTexts;
  final AssetButtonComponent _retryButton;
  final AssetButtonComponent _continueButton;
  final AssetButtonComponent _campaignButton;

  bool get canContinue => isSuccess && onContinue != null;

  /// Loads UI sprites and creates the result screen without saving rewards.
  static Future<StageResultComponent> load(
    Images images, {
    required CampaignUiLabels labels,
    required EdgeInsets safeAreaInsets,
    required bool isSuccess,
    required List<String> rewardLines,
    String? progressMessage,
    required VoidCallback onRetry,
    VoidCallback? onContinue,
    required VoidCallback onCampaign,
  }) async {
    final font = await UiBitmapFont.load(images, color: GameColors.paperInk);
    final panelSprite = await TinySwordsSprites.panel(
      images,
      TinySwordsSprites.paper,
    );
    final goldCoinPath = TinySwordsSprites.goldCoin.startsWith(images.prefix)
        ? TinySwordsSprites.goldCoin.substring(images.prefix.length)
        : TinySwordsSprites.goldCoin;
    final goldCoinSprite = Sprite(await images.load(goldCoinPath))
      ..paint.filterQuality = FilterQuality.none;
    final backdrop = RectangleComponent(
      paint: Paint()..color = const Color(0xC0080C12),
      priority: -1,
    );
    final inputShield = TapShieldComponent(priority: 1);
    final panel = AssetPanelComponent(
      sprite: panelSprite,
      size: Vector2(_panelWidth, _panelHeightWithRewards),
    );
    final rewardCard = PixelRewardCardComponent();
    final rewardIcon = TinySwordsRewardIconComponent(sprite: goldCoinSprite)
      ..isVisible = isSuccess && rewardLines.isNotEmpty;
    final title = TextComponent<SpriteFontRenderer>(
      text: isSuccess ? labels.completed : labels.failed,
      textRenderer: font.withColor(GameColors.headingInk),
      anchor: Anchor.center,
    );
    final rewardsHeader = TextComponent<SpriteFontRenderer>(
      text: isSuccess && rewardLines.isNotEmpty ? labels.rewards : '',
      textRenderer: font.withColor(GameColors.accentInk),
      anchor: Anchor.center,
    );
    final progressNote = TextComponent<SpriteFontRenderer>(
      text: progressMessage ?? '',
      textRenderer: font,
      anchor: Anchor.center,
    );
    final rewardTexts = [
      for (final line in rewardLines)
        TextComponent<SpriteFontRenderer>(
          text: line,
          textRenderer: font,
          anchor: Anchor.center,
        ),
    ];
    final retryButton =
        await AssetButtonComponent.load(
            images,
            buttonSize: GameButtonSize.medium,
            size: Vector2(_buttonWidth, _buttonHeight),
            label: labels.retry,
            labelRenderer: font,
            onPressed: onRetry,
          )
          ..priority = 2;
    final continueButton =
        await AssetButtonComponent.load(
            images,
            buttonSize: GameButtonSize.medium,
            size: Vector2(_buttonWidth, _buttonHeight),
            label: labels.continueCampaign,
            labelRenderer: font,
            onPressed: onContinue,
          )
          ..isVisible = isSuccess && onContinue != null
          ..enabled = isSuccess && onContinue != null
          ..priority = 2;
    final campaignButton =
        await AssetButtonComponent.load(
            images,
            buttonSize: GameButtonSize.medium,
            size: Vector2(_buttonWidth, _buttonHeight),
            label: labels.campaign,
            labelRenderer: font,
            onPressed: onCampaign,
          )
          ..priority = 2;

    return StageResultComponent._(
      isSuccess: isSuccess,
      rewardLines: List.unmodifiable(rewardLines),
      progressMessage: progressMessage,
      onContinue: onContinue,
      safeAreaInsets: safeAreaInsets,
      backdrop: backdrop,
      inputShield: inputShield,
      panel: panel,
      rewardCard: rewardCard,
      rewardIcon: rewardIcon,
      title: title,
      rewardsHeader: rewardsHeader,
      progressNote: progressNote,
      rewardTexts: rewardTexts,
      retryButton: retryButton,
      continueButton: continueButton,
      campaignButton: campaignButton,
    );
  }

  void updateSafeAreaInsets(EdgeInsets value) {
    if (value == safeAreaInsets) return;
    safeAreaInsets = value;
    if (size.x > 0 && size.y > 0) onGameResize(size.clone());
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
    final layout = ResponsiveUiLayout(
      viewportSize: size,
      safeAreaInsets: safeAreaInsets,
    );
    final bounds = layout.contentBounds;
    final scale = layout.scale;
    _retryButton.responsiveTextScale = scale;
    _continueButton.responsiveTextScale = scale;
    _campaignButton.responsiveTextScale = scale;
    final panelWidth = (bounds.width - GameHudStyle.edge * 4)
        .clamp(0.0, _panelWidth * scale)
        .toDouble()
        .roundToDouble();
    final hasRewards = isSuccess && rewardLines.isNotEmpty;
    final hasProgressMessage = progressMessage?.isNotEmpty ?? false;
    final extraRewardRows = math.max(0, _rewardTexts.length - 1);
    final designPanelHeight = isSuccess
        ? hasRewards
              ? _panelHeightWithRewards +
                    extraRewardRows * _extraPanelHeightPerReward
              : hasProgressMessage
              ? _panelHeightWithProgress
              : _panelHeightForBadgeOnly
        : hasProgressMessage
        ? _panelHeightForFailureNote
        : _panelHeightForFailure;
    final panelHeight = math
        .min(bounds.height - 16, designPanelHeight * scale)
        .roundToDouble();
    final panelLeft = (bounds.left + (bounds.width - panelWidth) / 2)
        .roundToDouble();
    final panelTop = (bounds.top + (bounds.height - panelHeight) / 2)
        .roundToDouble();
    final panelCenterX = panelLeft + panelWidth / 2;
    _backdrop.size = size;
    _inputShield.size = size;
    _panel
      ..size.setValues(panelWidth, panelHeight)
      ..position.setValues(panelLeft, panelTop);
    final cardHeight =
        ((_rewardCardHeight + extraRewardRows * _extraRewardCardHeightPerLine) *
                scale)
            .roundToDouble();
    final cardTop =
        (panelTop +
                (hasProgressMessage
                        ? _rewardCardBelowNoteTopInset
                        : _rewardCardTopInset) *
                    scale)
            .roundToDouble();
    _rewardCard
      ..isVisible = hasRewards
      ..pixelScale = scale
      ..size.setValues(
        (panelWidth - _rewardCardSideInset * scale).roundToDouble(),
        cardHeight,
      )
      ..position.setValues(
        (panelCenterX - _rewardCard.width / 2).roundToDouble(),
        cardTop,
      );
    _rewardsHeader
      ..text = hasRewards
          ? (_rewardsHeader.textRenderer as UiBitmapFontRenderer).sanitize(
              _rewardsHeader.text,
            )
          : ''
      ..scale.setValues(
        AppTypography.bitmapScale(
          AppTypography.titleSmallSize,
          responsiveScale: scale,
        ),
        AppTypography.bitmapScale(
          AppTypography.titleSmallSize,
          responsiveScale: scale,
        ),
      );
    final headerWidth = _rewardsHeader.width * _rewardsHeader.scale.x;
    final iconSize = (_rewardIconSize * scale).roundToDouble();
    final headerGap = (_rewardIconHeaderGap * scale).roundToDouble();
    final rewardsGroupWidth = iconSize + headerGap + headerWidth;
    _rewardIcon
      ..isVisible = hasRewards
      ..size = Vector2.all(iconSize)
      ..position.setValues(
        (panelCenterX - rewardsGroupWidth / 2 + iconSize / 2).roundToDouble(),
        (cardTop + _rewardHeaderTopInset * scale).roundToDouble(),
      );
    _title
      ..position.setValues(
        panelCenterX,
        (panelTop + _titleTopInset * scale).roundToDouble(),
      )
      ..scale.setValues(
        AppTypography.bitmapScale(
          AppTypography.headlineSmallSize,
          responsiveScale: scale,
        ),
        AppTypography.bitmapScale(
          AppTypography.headlineSmallSize,
          responsiveScale: scale,
        ),
      );
    final noteScale = AppTypography.bitmapScale(
      AppTypography.bodyMediumSize,
      responsiveScale: scale,
    );
    _progressNote
      ..scale.setValues(noteScale, noteScale)
      ..text = hasProgressMessage
          ? (_progressNote.textRenderer as UiBitmapFontRenderer).wrap(
              progressMessage ?? '',
              (panelWidth - _progressMaxWidthInset * scale) / noteScale,
            )
          : ''
      ..position.setValues(
        panelCenterX,
        (panelTop +
                (isSuccess
                        ? (hasRewards
                              ? _successNoteTopWithRewards
                              : _successNoteTop)
                        : _failureNoteTop) *
                    scale)
            .roundToDouble(),
      );
    _rewardsHeader.position.setValues(
      (panelCenterX -
              rewardsGroupWidth / 2 +
              iconSize +
              headerGap +
              headerWidth / 2)
          .roundToDouble(),
      (cardTop + _rewardHeaderTopInset * scale).roundToDouble(),
    );
    for (var index = 0; index < _rewardTexts.length; index++) {
      _rewardTexts[index]
        ..position.setValues(
          panelCenterX,
          (cardTop +
                  (_rewardFirstLineTopInset + index * _rewardLineGap) * scale)
              .roundToDouble(),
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
    }

    final buttonCount = canContinue ? 3 : 2;
    final gap = (_buttonGap * scale).roundToDouble();
    final sidePadding = _buttonSidePadding * scale;
    final availableWidth =
        panelWidth - sidePadding * 2 - gap * (buttonCount - 1);
    final buttonWidth = (availableWidth / buttonCount)
        .clamp(0.0, _buttonWidth * scale)
        .toDouble()
        .roundToDouble();
    final buttonHeight = math
        .max(GameHudStyle.minimumTouchSize, _buttonHeight * scale)
        .roundToDouble();
    final groupWidth = buttonCount * buttonWidth + (buttonCount - 1) * gap;
    final firstButtonX = (panelCenterX - groupWidth / 2).roundToDouble();
    final buttonY =
        (panelTop + panelHeight - buttonHeight - _buttonFooterInset * scale)
            .roundToDouble();
    _retryButton
      ..size = Vector2(buttonWidth, buttonHeight)
      ..position.setValues(firstButtonX, buttonY);
    _continueButton
      ..size = Vector2(buttonWidth, buttonHeight)
      ..position.setValues(firstButtonX + buttonWidth + gap, buttonY);
    _campaignButton
      ..size = Vector2(buttonWidth, buttonHeight)
      ..position.setValues(
        firstButtonX + (buttonWidth + gap) * (buttonCount - 1),
        buttonY,
      );
  }
}

/// Pixel-edged recessed surface that gives the reward summary its own focus.
class PixelRewardCardComponent extends PositionComponent with HasVisibility {
  static const double _borderWidth = 2;

  double pixelScale = 1;

  @override
  void render(Canvas canvas) {
    if (!isVisible || size.isZero()) return;
    final border = math.max(1.0, (_borderWidth * pixelScale).roundToDouble());
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(
      bounds,
      Paint()
        ..color = GameColors.resultRewardCardBorder
        ..isAntiAlias = false,
    );
    canvas.drawRect(
      Rect.fromLTRB(border, border, size.x - border, size.y - border),
      Paint()
        ..color = GameColors.resultRewardCardSurface
        ..isAntiAlias = false,
    );
    canvas.drawRect(
      Rect.fromLTWH(border, border, size.x - 2 * border, border),
      Paint()
        ..color = GameColors.resultRewardCardHighlight
        ..isAntiAlias = false,
    );
  }
}

/// Tiny Swords coin used to mark the reward summary.
class TinySwordsRewardIconComponent extends SpriteComponent with HasVisibility {
  TinySwordsRewardIconComponent({required Sprite sprite})
    : super(sprite: sprite, anchor: Anchor.center);
}

import 'package:gunwave/data/constants/game/game_color.dart';

/// Asset and animation measurements shared by the Flame menu scenes.
abstract final class GameMenuStyle {
  static const contentInset = 16.0;
  static const sectionGap = 16.0;
  static const actionGap = 8.0;
  static const actionHeight = 52.0;
  static const footerHeight = 64.0;
  static const minimumShopCardWidth = 160.0;
  static const minimumShopCardHeight = 208.0;
  static const preferredShopCardHeight = 300.0;
  static const maximumShopCardColumns = 4;
  static const shopCardGap = 12.0;
  static const stackedContentWidth = 600.0;
  // Sprite frames include transparent padding; the body is about one third
  // of this rendered frame size. Feet stay in map coordinates.
  static const islandHeroFrameSize = 168.0;
  // Share the map's world scale instead of keeping an oversized screen sprite.
  static const islandHeroWorldScale = 2.0;
  static const homeIslandZoom = 1.35;
  static const islandHeroTouchSize = 48.0;
  static const islandPortraitCardHeight = 132.0;
  static const islandLandscapeCardWidth = 420.0;
  static const islandCaptionHeight = 28.0;
  static const homeSettingsWidth = 136.0;
  static const homeSettingsWidthRatio = 0.30;
  static const homeHeroShopWidth = 180.0;
  static const homePlayWidth = 220.0;
  static const homeBackWidth = 100.0;
  static const homePortraitPlayRatio = 0.40;
  static const homeLandscapePlayRatio = 0.28;
  static const homeMenuMaxWidth = 920.0;
  static const homePlayWeight = 1.25;
  static const homeMenuWeight =
      4.25; // Three utilities plus the wider Play action.
  static const homePageInset = 12.0;
  static const homeActionGap = 12.0;
  static const homeUtilityHeight = 52.0;
  static const homeUtilityWidth = 120.0;
  static const homeCurrencyHeight = 40.0;
  static const homePlayHeight = 64.0;
  static const homePortraitHeroRatio = 0.43;
  static const homeLandscapeHeroRatio = 0.40;
  static const homeCampaignActionRatio = 0.40;
  static const homeHubMaxWidth = 1600.0;
  static const homeHubMaxHeight = 900.0;
  static const homeHubWidthRatio = 0.94;
  static const homeHubHeightRatio = 0.88;
  static const homeHubPanelHeightRatio = 0.84;
  static const homeHubHeroWidthRatio = 0.98;
  static const homeHubHeroHeightRatio = 0.88;
  static const homeHubHeroCenterYRatio = 0.45;
  static const homeHubHeroNameCenterYRatio = 0.90;
  static const loadoutMaxWidth = 1600.0;
  static const loadoutMaxHeight = 900.0;
  static const loadoutWidthRatio = 0.94;
  static const loadoutHeightRatio = 0.90;
  static const loadoutContentHeight = 380.0;
  static const loadoutAbilityNameBottomInset = 82.0;
  static const loadoutAbilityDetailBottomInset = 52.0;
  static const loadoutHeroColumnRatio = 0.44;
  static const loadoutPreviewWidthRatio = 0.76;
  static const loadoutPreviewHeightRatio = 0.78;
  static const loadoutPreviewCenterYRatio = 0.52;
  static const shopMaxWidth = 1600.0;
  static const shopMaxHeight = 900.0;
  static const shopWidthRatio = 0.95;
  static const shopHeightRatio = 0.92;
  static const shopPreviewWidthRatio = 0.56;
  static const shopPreviewHeightRatio = 0.56;
  static const shopPreviewCenterYRatio = 0.28;
  static const shopNameCenterYRatio = 0.63;
  static const shopPriceCenterYRatio = 0.73;
  static const shopActionCenterYRatio = 0.89;
  static const shopActionHeightRatio = 0.20;
  static const settingsMaxWidth = 1000.0;
  static const settingsContentHeight = 390.0;
  static const briefingMaxWidth = 1600.0;
  static const briefingMaxHeight = 900.0;
  static const campaignMapNodeScaleReferenceHeight = 720.0;
  static const campaignMapMaximumNodeScale = 1.5;
  static const briefingWidthRatio = 0.96;
  static const briefingHeightRatio = 0.92;
  static const backgroundZoomScale = 1.45;
  // forest.png's visible island is centered at x=1312 of its 3200px canvas.
  static const backgroundMapContentCenterXRatio = 0.41;
  static const spriteFrameSize = 192.0;
  static const heroIdleFrameCount = 6;
  static const monsterIdleFrameCount = 7;
  static const previewFrameDuration = 0.08;
  static const backdropColor = GameColors.primary;
  static const inkColor = GameColors.paperInk;
  static const headingInkColor = GameColors.headingInk;
  static const accentInkColor = GameColors.accentInk;
  static const mutedInkColor = GameColors.mutedInk;
  // Denser bitmap text needs a stronger hierarchy on the large paper surfaces.
  static const paperHeadingSize = 34.0;
  static const paperTitleSize = 26.0;
  static const paperBodySize = 20.0;
  static const paperMetadataSize = 18.0;
  static const lightInkColor = GameColors.uiText;
}

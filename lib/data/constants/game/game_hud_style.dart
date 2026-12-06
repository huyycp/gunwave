import 'package:flutter/material.dart';

/// Shared dimensions and contrast colors for the compact in-game HUD.
abstract final class GameHudStyle {
  static const hitHighlight = Color(0xFFFFDBB0);
  static const damageReactionDuration = .100;
  static const damageRecoilPixels = 2.0;
  static const hitImpactFrameWidth = 50.0;
  static const hitImpactFrameHeight = 44.0;
  static const hitImpactFrameCount = 4;
  static const hitImpactFrameDuration = .030;
  static const hitImpactSpriteScale = 1.15;
  static const hitImpactPeriodicOpacity = .4;
  static const abilityCountdownTextScale = 1.25;
  static const edge = 6.0;
  static const gap = 6.0;
  static const panelPadding = 12.0;
  static const minimumTouchSize = 48.0;
  static const minimumGameplayUiScale = 1.0;
  static const compactButtonLabelMaxHeight = 52.0;
  static const prominentButtonLabelMinHeight = 60.0;
  static const minimumButtonLabelSize = 12.0;
  static const compactButtonLabelSize = 16.0;
  static const standardButtonLabelSize = 18.0;
  static const prominentButtonLabelSize = 20.0;
  static const buttonLabelVerticalInset = 10.0;
  static const buttonLabelInsetRatio = 0.12;
  // Keep button labels from shrinking as quickly as controls on phone layouts.
  static const minimumButtonTextScale = 0.85;
  static const buttonLabelHorizontalInset = 16.0;
  // The Tiny Swords button's lower shadow puts its optical center above its
  // geometric center. This offset is measured at the medium asset height.
  static const buttonLabelOpticalReferenceHeight = 56.0;
  static const buttonLabelOpticalYOffset = -5.0;

  static double buttonLabelOpticalOffsetForHeight(double height) =>
      buttonLabelOpticalYOffset * height / buttonLabelOpticalReferenceHeight;
  static const uiFontScale = 1.0;
  static const playerPanelMaxWidth = 320.0;
  static const healthHeight = 20.0;
  static const healthWorldWidth = 80.0;
  static const healthWorldHeight = 12.0;
  static const joystickDiameter = 128.0;
  static const joystickKnobDiameter = 64.0;
  static const touchAttackSize = 72.0;
  static const touchEdge = 24.0;
  static const touchControlGap = 12.0;
  static const healthInset = 2.0;
  static const healthSeparatorWidth = 1.0;
  static const criticalHealthRatio = .25;
  static const abilitySize = 56.0;
  static const abilityIconSize = 26.0;
  static const abilityBadgeSize = 28.0;
  static const abilityBadgeTopInset = 5.0;
  static const abilityLabelOffsetY = 14.0;
  static const abilityBadgeCellSize = 3.0;
  static const abilityReadyPulseDuration = .45;
  static const noticeRevealDuration = .18;
  static const noticeRevealOffset = 18.0;
  static const healthBackground = Color(0xFF641C25);
  static const healthFill = Color(0xFF238B50);
  static const healthCriticalFill = Color(0xFFE64A3B);
  static const healthFrame = Color(0xFF1B1420);
  static const healthSeparator = Color(0x88211621);
  static const panel = Color(0xDB152134);
  static const foreground = Colors.white;
  static const damageTaken = Color(0xFFFF7777);
  static const damageDealt = Color(0xFFFFDB78);
  static const abilityGlyphOutline = Color(0xFF171525);
  static const abilityCooldownOverlay = Color(0xB8171525);
  static const abilityReadyPulse = Color(0xFFFFE28A);
  static const healthFrameHitTint = Color(0xFFFF9E9E);
  static const statusBuffBorder = Color(0xFF3FA66A);
  static const statusDebuffBorder = Color(0xFFD94A4A);
  static const trailChipTopRatio = 0.25;
  static const trailChipHeightRatio = 0.5;
  static const statusBorderWidth = 2.0;
}

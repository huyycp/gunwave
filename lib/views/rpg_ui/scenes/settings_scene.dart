import 'package:gunwave/data/models/combat_feedback_preferences.dart';

import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/data/constants/game/game_play_mode.dart';
import 'package:gunwave/localization/app_locale_mode.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/scenes/rpg_menu_scene.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';

/// Asset-rendered settings scene for language and game input preferences.
class SettingsScene extends RpgMenuScene {
  SettingsScene({
    required super.snapshot,
    required super.labels,
    required super.actions,
    required super.safeAreaInsets,
    required super.onNavigate,
  });

  late final AssetPanelComponent _panel;
  late final TextComponent<SpriteFontRenderer> _title;
  late final TextComponent<SpriteFontRenderer> _languageLabel;
  late final TextComponent<SpriteFontRenderer> _gameControlsLabel;
  late final TextComponent<SpriteFontRenderer> _cameraHint;
  late final AssetButtonComponent _backButton;
  late final List<AssetButtonComponent> _localeButtons;
  late final List<AssetButtonComponent> _playModeButtons;
  final List<AssetButtonComponent> _feedbackButtons = [];

  @override
  Future<void> loadScene() async {
    _panel = addPanel(Vector2.all(1));
    _title = addText(
      labels.settings,
      fontSize: AppTypography.headlineMediumSize,
    );
    _languageLabel = addText(
      labels.language,
      fontSize: AppTypography.bodyLargeSize,
    );
    _gameControlsLabel = addText(
      labels.gameControls,
      fontSize: AppTypography.bodyLargeSize,
    );
    _cameraHint = addText(
      labels.gestureCameraHint,
      fontSize: AppTypography.bodySmallSize,
      muted: true,
    );
    _backButton = await addButton(
      labels.back,
      actions.onBack,
      buttonSize: Vector2(150, 56),
    );
    final modes = [
      (AppLocaleMode.system, labels.deviceLanguage),
      (AppLocaleMode.english, labels.english),
      (AppLocaleMode.vietnamese, labels.vietnamese),
    ];
    _localeButtons = [
      for (final (mode, title) in modes)
        await addButton(
          title,
          () => actions.onSelectLocale(mode),
          buttonSize: Vector2(232, 64),
          enabled: snapshot.localeMode != mode,
          selected: snapshot.localeMode == mode,
        ),
    ];
    final playModes = [
      (GamePlayMode.joystick, labels.joystick),
      (GamePlayMode.keyboard, labels.keyboard),
      (GamePlayMode.gesture, labels.gesture),
    ];
    _playModeButtons = [
      for (final (mode, title) in playModes)
        await addButton(
          snapshot.selectedPlayMode == mode ? '[x] $title' : title,
          () => actions.onSelectPlayMode(mode),
          buttonSize: Vector2(200, 56),
          selected: snapshot.selectedPlayMode == mode,
        ),
    ];
    for (var i = 0; i < 4; i++) {
      final index = i;
      _feedbackButtons.add(
        await addButton('', () {
          final p = snapshot.feedbackPreferences;
          actions.onFeedbackPreferences?.call(
            CombatFeedbackPreferences(
              shake: index == 0 ? (p.shake + 1) % 3 : p.shake,
              hitPause: index == 1 ? !p.hitPause : p.hitPause,
              haptics: index == 2 ? !p.haptics : p.haptics,
              sfx: index == 3 ? !p.sfx : p.sfx,
            ),
          );
        }, buttonSize: Vector2(140, 48)),
      );
    }
    _updateFeedbackLabels();
  }

  @override
  void applySnapshot(RpgMenuSnapshot value) {
    super.applySnapshot(value);
    if (!isLoaded) return;
    _updateFeedbackLabels();
    final modes = [
      GamePlayMode.joystick,
      GamePlayMode.keyboard,
      GamePlayMode.gesture,
    ];
    final titles = [labels.joystick, labels.keyboard, labels.gesture];
    for (var i = 0; i < modes.length; i++) {
      final selected = value.selectedPlayMode == modes[i];
      _playModeButtons[i]
        ..selected = selected
        ..label = selected ? '[x] ${titles[i]}' : titles[i];
    }
  }

  void _updateFeedbackLabels() {
    final p = snapshot.feedbackPreferences;
    final values = [
      '${labels.cameraShake}: ${[labels.off, labels.low, labels.normal][p.shake]}',
      '${labels.hitPause}: ${p.hitPause ? labels.on : labels.off}',
      '${labels.haptics}: ${p.haptics ? labels.on : labels.off}',
      '${labels.sfx}: ${p.sfx ? labels.on : labels.off}',
    ];
    for (var i = 0; i < _feedbackButtons.length; i++) {
      _feedbackButtons[i].label = values[i];
    }
  }

  @override
  void layoutScene() {
    final bounds = contentBounds;
    final scale = uiScale;
    final panelWidth = math.min(
      bounds.width - 16,
      GameMenuStyle.settingsMaxWidth * scale,
    );
    final panelHeight = math.min(
      bounds.height - 16,
      GameMenuStyle.settingsContentHeight * scale,
    );
    final left = bounds.center.dx - panelWidth / 2;
    final top = bounds.center.dy - panelHeight / 2;
    final vertical =
        panelWidth < GameMenuStyle.stackedContentWidth && panelHeight > 540;
    const gap = GameMenuStyle.actionGap;
    const height = GameMenuStyle.actionHeight;
    _panel
      ..size = Vector2(panelWidth, panelHeight)
      ..position = Vector2(left, top);
    _title.position = Vector2(bounds.center.dx, top + 28 * scale);
    fitText(_title, labels.settings, panelWidth - 32);
    _languageLabel.position = Vector2(
      bounds.center.dx,
      top + (vertical ? 78 : 64) * scale,
    );
    _gameControlsLabel.position = Vector2(
      bounds.center.dx,
      top + (vertical ? 302 : 142) * scale,
    );
    _backButton
      ..size = Vector2(150 * scale, math.max(48, height * scale))
      ..position = Vector2(bounds.center.dx, top + panelHeight - 12 * scale)
      ..anchor = Anchor.bottomCenter;
    if (vertical) {
      final width = math.min(280.0 * scale, panelWidth - 32 * scale);
      final buttonHeight = math.max(height, height * scale);
      for (var index = 0; index < 3; index++) {
        _localeButtons[index]
          ..size = Vector2(width, buttonHeight)
          ..position = Vector2(
            bounds.center.dx,
            top + (120 + index * (height + gap)) * scale,
          );
        _playModeButtons[index]
          ..size = Vector2(width, buttonHeight)
          ..position = Vector2(
            bounds.center.dx,
            top + (344 + index * (height + gap)) * scale,
          );
      }
      _cameraHint.position = Vector2(bounds.center.dx, top + 522 * scale);
    } else {
      const scaledGap = gap;
      final buttonHeight = math.max(height, height * scale);
      final width = math.min(
        232 * scale,
        (panelWidth - 32 * scale - scaledGap * 2) / 3,
      );
      _layoutButtonRow(
        _localeButtons,
        centerX: bounds.center.dx,
        y: top + 100 * scale,
        width: width,
        height: buttonHeight,
        gap: scaledGap,
      );
      _layoutButtonRow(
        _playModeButtons,
        centerX: bounds.center.dx,
        y: top + 178 * scale,
        width: width,
        height: buttonHeight,
        gap: scaledGap,
      );
      _cameraHint.position = Vector2(bounds.center.dx, top + 142 * scale);
    }
    if (!vertical) {
      _backButton
        ..anchor = Anchor.centerLeft
        ..position = Vector2(left + 12 * scale, top + 28 * scale)
        ..size = Vector2(96 * scale, math.max(48, 48 * scale));
      fitText(_title, labels.settings, panelWidth - 240);
    }
    _cameraHint.text = '';
    const scaledGap = gap;
    final feedbackHeight = math.max(48.0, 48 * scale);
    final feedbackWidth = math.min(
      340 * scale,
      (panelWidth - 32 * scale - scaledGap) / 2,
    );
    final feedbackTop = vertical
        ? top + (panelHeight / scale - 170) * scale
        : top +
              178 * scale +
              math.max(height, height * scale) / 2 +
              scaledGap +
              feedbackHeight / 2;
    _layoutButtonRow(
      _feedbackButtons.sublist(0, 2),
      centerX: bounds.center.dx,
      y: feedbackTop,
      width: feedbackWidth,
      height: feedbackHeight,
      gap: scaledGap,
    );
    _layoutButtonRow(
      _feedbackButtons.sublist(2, 4),
      centerX: bounds.center.dx,
      y: feedbackTop + feedbackHeight + scaledGap,
      width: feedbackWidth,
      height: feedbackHeight,
      gap: scaledGap,
    );
  }

  void _layoutButtonRow(
    List<AssetButtonComponent> buttons, {
    required double centerX,
    required double y,
    required double width,
    required double height,
    required double gap,
  }) {
    for (var index = 0; index < buttons.length; index++) {
      buttons[index]
        ..size = Vector2(width, height)
        ..position = Vector2(
          centerX + (index - (buttons.length - 1) / 2) * (width + gap),
          y,
        );
    }
  }
}

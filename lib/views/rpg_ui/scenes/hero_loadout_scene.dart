import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';
import 'package:gunwave/views/game/abilities/ability_visual_style.dart';

import 'dart:math' as math;
import 'dart:async';

import 'package:gunwave/views/rpg_ui/components/scrollable_menu_content.dart';

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/constants/game/game_button.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/data/models/character_model.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/scenes/rpg_menu_scene.dart';
import 'package:gunwave/views/game/ui/responsive_ui_layout.dart';

/// Hero selection and stat summary immediately before a local stage launch.
class HeroLoadoutScene extends RpgMenuScene {
  HeroLoadoutScene({
    required super.snapshot,
    required super.labels,
    required super.actions,
    required super.safeAreaInsets,
    required super.onNavigate,
    this.backToHost = false,
    this.backPage = RpgMenuPage.stageBriefing,
  });

  final bool backToHost;
  final RpgMenuPage backPage;

  late final AssetPanelComponent _heroPanel;
  late final AssetPanelComponent _statsPanel;
  late final TextComponent<SpriteFontRenderer> _title;
  late final TextComponent<SpriteFontRenderer> _heroName;
  late final TextComponent<SpriteFontRenderer> _abilityName;
  late final TextComponent<SpriteFontRenderer> _abilityDetail;
  late final AbilityBadgeComponent _abilityIcon;
  late final TextComponent<SpriteFontRenderer> _statusPoints;
  late final TextComponent<SpriteFontRenderer> _emptyState;
  late final TextComponent<SpriteFontRenderer> _feedback;
  final heroStrip = ScrollableMenuContent(horizontal: true);
  final List<AssetButtonComponent> _heroChoices = [];
  int _previewRevision = 0;
  late final AssetButtonComponent _backButton;
  late final AssetButtonComponent _shopButton;
  late final AssetButtonComponent _launchButton;
  final List<_HeroStatRow> _statRows = [];
  SpriteAnimationComponent? _heroPreview;

  CharacterModel? get _hero => snapshot.selectedHero;

  @override
  Future<void> loadScene() async {
    _heroPanel = addPanel(Vector2.all(1));
    _statsPanel = addPanel(Vector2.all(1));
    _title = addText(
      labels.heroLoadout,
      fontSize: AppTypography.headlineMediumSize,
      light: true,
    );
    _heroName = addText(
      _hero?.name ??
          (snapshot.isLoading ? labels.loading : labels.noCharacters),
      fontSize: AppTypography.titleLargeSize,
    );
    _abilityName = addText(
      _hero?.ability?.name ?? labels.selectHero,
      fontSize: AppTypography.titleMediumSize,
      muted: true,
    );
    _abilityName.priority = 2;
    _abilityDetail = addText(
      '',
      fontSize: AppTypography.bodySmallSize,
      muted: true,
    );
    _abilityDetail.priority = 2;
    _abilityIcon = AbilityBadgeComponent(
      style: AbilityVisualStyle.forKey(_hero?.ability?.key ?? ''),
      size: Vector2.all(24),
    );
    _abilityIcon.priority = 2;
    add(_abilityIcon);
    _statusPoints = addText(
      '${labels.statusPoints}: ${_hero?.sp ?? 0}',
      fontSize: AppTypography.titleMediumSize,
    );
    _emptyState = addText(
      snapshot.ownedHeroes.isEmpty
          ? (snapshot.isLoading ? labels.loading : labels.noCharacters)
          : '',
      fontSize: AppTypography.titleMediumSize,
    );
    _feedback = addText(
      snapshot.feedbackLabel(labels),
      fontSize: AppTypography.bodyMediumSize,
      light: true,
    );
    _heroPreview = await loadHeroPreview(_hero, size: Vector2.all(180));
    _cropPreview(_heroPreview);
    _statRows.addAll(
      await Future.wait([
        _createStatRow(labels.health, _hero?.hp ?? 0, CharacterAttr.hp),
        _createStatRow(labels.strength, _hero?.str ?? 0, CharacterAttr.str),
        _createStatRow(labels.vitality, _hero?.vit ?? 0, CharacterAttr.vit),
        _createStatRow(labels.agility, _hero?.agi ?? 0, CharacterAttr.agi),
      ]),
    );
    add(heroStrip);
    await _rebuildHeroChoices();
    _backButton = await addButton(
      labels.back,
      backToHost ? actions.onBack : () => onNavigate(backPage),
      buttonSize: Vector2(154, 56),
    );
    _shopButton = await addButton(
      labels.shop,
      () => onNavigate(RpgMenuPage.shop),
      buttonSize: Vector2(154, 56),
    );
    final stage = snapshot.selectedStage;
    _launchButton = await addButton(
      backPage == RpgMenuPage.stageBriefing ? labels.startRound : labels.play,
      () {
        final hero = _hero;
        if (stage != null && hero != null && snapshot.isStageUnlocked(stage)) {
          actions.onLaunchStage(stage, hero);
        }
      },
      buttonSize: Vector2(186, 62),
      assetSize: GameButtonSize.medium,
      enabled:
          !snapshot.isLoading &&
          snapshot.pendingMutation == null &&
          _hero != null &&
          stage != null &&
          snapshot.isStageUnlocked(stage),
    );
  }

  Future<_HeroStatRow> _createStatRow(
    String label,
    int value,
    CharacterAttr attr,
  ) async {
    final labelText = addText(
      label,
      fontSize: AppTypography.titleMediumSize,
      anchor: Anchor.centerLeft,
    );
    labelText.priority = 2;
    final valueText = addText(
      '$value',
      fontSize: AppTypography.titleMediumSize,
    );
    valueText.priority = 2;
    final plus = await addButton(
      '+',
      () {
        final hero = _hero;
        if (hero != null && hero.sp > 0) {
          actions.onUpgradeHero(hero, attr);
        }
      },
      buttonSize: Vector2(52, 48),
      assetSize: GameButtonSize.small,
      enabled: (_hero?.sp ?? 0) > 0 && snapshot.pendingMutation == null,
    );
    return _HeroStatRow(labelText, valueText, plus, attr);
  }

  void _selectHero(int index) {
    if (snapshot.ownedHeroes.isEmpty) return;
    final nextIndex =
        (index % snapshot.ownedHeroes.length + snapshot.ownedHeroes.length) %
        snapshot.ownedHeroes.length;
    actions.onSelectHero(nextIndex);
  }

  Future<void> _rebuildHeroChoices() async {
    for (final choice in _heroChoices) {
      choice.removeFromParent();
    }
    _heroChoices.clear();
    for (var i = 0; i < snapshot.ownedHeroes.length; i++) {
      final index = i;
      final choice = await addButton(
        snapshot.ownedHeroes[i].name,
        () => _selectHero(index),
        buttonSize: Vector2(120, 56),
        selected: i == snapshot.selectedHeroIndex,
      );
      choice.removeFromParent();
      heroStrip.content.add(choice);
      _heroChoices.add(choice);
    }
  }

  Future<void> _syncChoicesAndLayout() async {
    await _rebuildHeroChoices();
    if (!isRemoving && !isRemoved && size.x > 0 && size.y > 0) {
      layoutScene();
    }
  }

  @override
  void applySnapshot(RpgMenuSnapshot value) {
    final previousHero = _hero?.id;
    final heroesChanged =
        _heroChoices.length != value.ownedHeroes.length ||
        Iterable.generate(
          _heroChoices.length,
          (i) => _heroChoices[i].label != value.ownedHeroes[i].name,
        ).any((changed) => changed);
    super.applySnapshot(value);
    if (!isLoaded) return;
    if (heroesChanged) unawaited(_syncChoicesAndLayout());
    for (var i = 0; i < _heroChoices.length; i++) {
      _heroChoices[i].selected = i == value.selectedHeroIndex;
    }
    final hero = _hero;
    _abilityIcon.style = AbilityVisualStyle.forKey(hero?.ability?.key ?? '');
    for (final row in _statRows) {
      row.value.text =
          '${switch (row.attr) {
            CharacterAttr.hp => hero?.hp ?? 0,
            CharacterAttr.str => hero?.str ?? 0,
            CharacterAttr.vit => hero?.vit ?? 0,
            CharacterAttr.agi => hero?.agi ?? 0,
          }}';
      row.plus.enabled = (hero?.sp ?? 0) > 0 && value.pendingMutation == null;
    }
    if (previousHero != hero?.id) unawaited(_refreshPreview());
    layoutScene();
  }

  // Idle art occupies the central body region of the padded 192px frame.
  void _cropPreview(SpriteAnimationComponent? preview) {
    for (final frame
        in preview?.animation?.frames ?? const <SpriteAnimationFrame>[]) {
      frame.sprite.srcPosition += Vector2(56, 40);
      frame.sprite.srcSize = Vector2(80, 112);
    }
  }

  Future<void> _refreshPreview() async {
    final revision = ++_previewRevision;
    final preview = await loadHeroPreview(_hero, size: Vector2.all(120));
    if (revision != _previewRevision || isRemoving || isRemoved) {
      preview?.removeFromParent();
      return;
    }
    _heroPreview?.removeFromParent();
    _cropPreview(preview);
    _heroPreview = preview;
    layoutScene();
  }

  String _abilitySummary() {
    final ability = _hero?.ability;
    if (ability == null) return '';
    final parts = <String>[];
    if (ability.description.isNotEmpty) parts.add(ability.description);
    final charges = ability.parameters['charges'];
    if (charges is int && charges > 0) {
      parts.add(labels.abilityChargesCount(charges));
    }
    return parts.join(' - ');
  }

  @override
  void layoutScene() {
    final bounds = contentBounds;
    final scale = uiScale;
    final width = math.min(
      bounds.width *
          (scale > ResponsiveUiLayout.baselineScale
              ? GameMenuStyle.loadoutWidthRatio
              : 1),
      GameMenuStyle.loadoutMaxWidth * scale,
    );
    final heightLimit = scale > ResponsiveUiLayout.baselineScale
        ? bounds.height * GameMenuStyle.loadoutHeightRatio
        : bounds.height;
    final height = math.min(
      heightLimit,
      math.min(
        (GameMenuStyle.loadoutContentHeight + 180) * scale,
        GameMenuStyle.loadoutMaxHeight * math.max(1, scale),
      ),
    );
    final left = bounds.center.dx - width / 2;
    final top = bounds.center.dy - height / 2;
    final gap = GameMenuStyle.sectionGap * scale;
    final stacked = width < GameMenuStyle.stackedContentWidth && height > 500;
    final bodyTop = top + 44 * scale;
    final bodyHeight = height - 180 * scale;
    final heroWidth = stacked
        ? width
        : width * GameMenuStyle.loadoutHeroColumnRatio;
    final heroHeight = stacked
        ? math.min(240.0 * scale, bodyHeight * 0.42)
        : bodyHeight;
    final statsLeft = stacked ? left : left + heroWidth + gap;
    final statsTop = stacked ? bodyTop + heroHeight + gap : bodyTop;
    final statsWidth = stacked ? width : width - heroWidth - gap;
    final statsHeight = stacked ? bodyHeight - heroHeight - gap : bodyHeight;
    _heroPanel
      ..size = Vector2(heroWidth, heroHeight)
      ..position = Vector2(left, bodyTop);
    _statsPanel
      ..size = Vector2(statsWidth, statsHeight)
      ..position = Vector2(statsLeft, statsTop);
    _title.position = Vector2(bounds.center.dx, top + 24 * scale);
    fitText(_title, labels.heroLoadout, width - 24 * scale);
    _heroName.position = Vector2(left + heroWidth / 2, bodyTop + 28 * scale);
    fitText(
      _heroName,
      _hero?.name ?? labels.noCharacters,
      heroWidth - 32 * scale,
    );
    _abilityName.position = Vector2(
      left + heroWidth / 2,
      bodyTop +
          heroHeight -
          GameMenuStyle.loadoutAbilityNameBottomInset * scale,
    );
    final ability = _hero?.ability;
    final keyHint = snapshot.selectedPlayMode.isKeyboard ? ' [K]' : '';
    fitText(
      _abilityName,
      ability == null
          ? labels.selectHero
          : '${ability.name}$keyHint (${labels.abilityCooldownSecondsLabel((ability.cooldownMs / 1000).ceil())})',
      heroWidth - 64 * scale,
    );
    _abilityIcon
      ..size = Vector2.all(24 * scale)
      ..position = Vector2(
        left + 26 * scale,
        bodyTop +
            heroHeight -
            GameMenuStyle.loadoutAbilityNameBottomInset * scale,
      );
    _abilityDetail.position = Vector2(
      left + heroWidth / 2,
      bodyTop +
          heroHeight -
          GameMenuStyle.loadoutAbilityDetailBottomInset * scale,
    );
    fitText(_abilityDetail, _abilitySummary(), heroWidth - 28 * scale);
    _statusPoints.textRenderer = stacked ? accentFont : lightFont;
    _statusPoints.position = stacked
        ? Vector2(statsLeft + statsWidth / 2, statsTop + 32 * scale)
        : Vector2(left + width - 100 * scale, top + 24 * scale);
    fitText(
      _statusPoints,
      '${labels.statusPoints}: ${_hero?.sp ?? 0}',
      stacked ? statsWidth - 24 * scale : 180 * scale,
    );
    final preview = _heroPreview;
    if (preview != null) {
      final previewHeight = math.max(
        32 * scale,
        math.min(240 * scale, heroHeight * 0.46),
      );
      preview
        ..size = Vector2(previewHeight * 80 / 112, previewHeight)
        ..position = Vector2(
          left + heroWidth / 2,
          bodyTop + 44 * scale + previewHeight / 2,
        );
    }
    _emptyState.position = Vector2(
      left + heroWidth / 2,
      bodyTop + heroHeight / 2,
    );
    heroStrip
      ..position = Vector2(left, top + height - 128 * scale)
      ..size = Vector2(width, 64 * scale)
      ..extent =
          _heroChoices.length * (160 * scale + GameMenuStyle.actionGap * scale);
    heroStrip.scrollTo(heroStrip.offset);
    for (var i = 0; i < _heroChoices.length; i++) {
      _heroChoices[i]
        ..responsiveTextScale = scale
        ..size = Vector2(160 * scale, 56 * scale)
        ..position = Vector2(
          i * (160 * scale + GameMenuStyle.actionGap * scale),
          (64 - 56) * scale / 2,
        )
        ..anchor = Anchor.topLeft;
    }
    final gridStats = statsHeight < 216;
    final rowTopInset = (stacked ? 68 : 32) * scale;
    final rowBottomInset = (stacked ? 120 : 96) * scale;
    final rowGap = math.max(
      56 * scale,
      (statsHeight - rowTopInset - rowBottomInset) / 3,
    );
    for (var index = 0; index < _statRows.length; index++) {
      final row = _statRows[index];
      final cellWidth = gridStats ? statsWidth / 2 : statsWidth;
      final cellLeft = statsLeft + (gridStats ? index % 2 * cellWidth : 0);
      final y =
          statsTop +
          (gridStats
              ? (32 + (index ~/ 2) * 84) * scale
              : rowTopInset + index * rowGap);
      row.label.position = Vector2(cellLeft + 16 * scale, y);
      fitText(
        row.label,
        [
          labels.health,
          labels.strength,
          labels.vitality,
          labels.agility,
        ][index],
        gridStats ? cellWidth - 24 * scale : statsWidth - 128 * scale,
      );
      row.value.position = Vector2(
        gridStats ? cellLeft + 32 * scale : statsLeft + statsWidth - 88 * scale,
        gridStats ? y + 32 * scale : y,
      );
      row.plus
        ..size = Vector2(math.max(48, 48 * scale), math.max(48, 48 * scale))
        ..position = Vector2(
          cellLeft + cellWidth - 16 * scale,
          gridStats ? y + 32 * scale : y,
        )
        ..anchor = Anchor.centerRight;
    }
    fitText(
      _feedback,
      snapshot.pendingMutation == null
          ? snapshot.feedbackLabel(labels)
          : labels.loading,
      width - 24 * scale,
    );
    _feedback.position = Vector2(bounds.center.dx, top + 24 * scale);
    if (_feedback.text.isNotEmpty) _title.text = '';
    const footerGap = GameMenuStyle.actionGap;
    final actionWidth = (width - footerGap * 2) / 3;
    final footer = [_backButton, _shopButton, _launchButton];
    for (var index = 0; index < footer.length; index++) {
      footer[index]
        ..size = Vector2(
          actionWidth,
          math.max(
            GameMenuStyle.actionHeight,
            GameMenuStyle.actionHeight * scale,
          ),
        )
        ..position = Vector2(
          left + index * (actionWidth + footerGap),
          top + height - GameMenuStyle.footerHeight * scale,
        )
        ..anchor = Anchor.topLeft;
    }
  }
}

class _HeroStatRow {
  const _HeroStatRow(this.label, this.value, this.plus, this.attr);

  final TextComponent<SpriteFontRenderer> label;
  final TextComponent<SpriteFontRenderer> value;
  final AssetButtonComponent plus;
  final CharacterAttr attr;
}

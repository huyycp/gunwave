import 'package:gunwave/data/constants/game/round_route_style.dart';

import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/constants/game/game_button.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/data/models/campaign_stage_model.dart';
import 'package:gunwave/data/models/reward_model.dart';
import 'package:gunwave/data/models/stage_round_model.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/components/round_route_component.dart';
import 'package:gunwave/views/rpg_ui/components/round_state_icon_component.dart';
import 'package:gunwave/views/rpg_ui/scenes/rpg_menu_scene.dart';

/// Stage details with a five-round roadmap separate from campaign stage nodes.
class StageBriefingScene extends RpgMenuScene {
  StageBriefingScene({
    required super.snapshot,
    required super.labels,
    required super.actions,
    required super.safeAreaInsets,
    required super.onNavigate,
  });

  late final AssetPanelComponent _panel;
  late final TextComponent<SpriteFontRenderer> _stageTitle;
  late final TextComponent<SpriteFontRenderer> _stageName;
  late final TextComponent<SpriteFontRenderer> _roundInfo;
  late final TextComponent<SpriteFontRenderer> _currentArrow;
  late final TextComponent<SpriteFontRenderer> _bossName;
  late final TextComponent<SpriteFontRenderer> _rewardsTitle;
  late final List<TextComponent<SpriteFontRenderer>> _rewardLines;
  late final AssetButtonComponent _backButton;
  late final AssetButtonComponent _playButton;
  late final TextComponent<SpriteFontRenderer> _heroLabel;
  final List<_RoundMarker> _roundMarkers = [];
  final _route = RoundRouteComponent();
  String? _selectedRound;
  String? _lockedNotice;
  SpriteAnimationComponent? _bossPreview;

  CampaignStageModel? get _stage => snapshot.selectedStage;

  @override
  Future<void> loadScene() async {
    final stage = _stage;
    _panel = addPanel(Vector2.all(1));
    _stageTitle = addText(
      stage == null ? labels.loading : labels.stageNumber(stage.order),
      fontSize: AppTypography.titleLargeSize,
      anchor: Anchor.centerLeft,
      muted: true,
    );
    _stageName = addText(
      stage == null ? '' : _stageNameFor(stage),
      fontSize: AppTypography.headlineMediumSize,
    );
    _roundInfo = addText(
      '',
      fontSize: AppTypography.bodyMediumSize,
      muted: true,
    );
    _currentArrow = addText(
      'v',
      fontSize: AppTypography.titleMediumSize,
      accent: true,
    );
    _currentArrow.priority = 4;
    StageRoundModel? bossRound;
    for (final round in stage?.rounds ?? const <StageRoundModel>[]) {
      if (round.isBoss) {
        bossRound = round;
        break;
      }
    }
    String? boss;
    for (final encounter in bossRound?.encounters ?? const []) {
      final enemy = stage?.enemyById(encounter.enemyId);
      if (enemy != null) {
        boss = enemy.name;
        _bossPreview = await loadMonsterPreview(enemy, size: Vector2.all(72));
        break;
      }
    }
    _bossName = addText(
      boss == null ? labels.boss : '${labels.boss}: $boss',
      fontSize: AppTypography.titleMediumSize,
    );
    _rewardsTitle = addText(
      labels.rewards,
      fontSize: AppTypography.titleLargeSize,
    );
    _rewardLines = [
      for (final reward in stage?.rewards ?? const <RewardModel>[])
        addText(_rewardLabel(reward), fontSize: AppTypography.bodyLargeSize),
    ];
    add(_route);
    if (stage != null) {
      _selectedRound = _resolveSelectedRoundId(stage, snapshot);
      for (final round in stage.rounds) {
        final marker = await addButton(
          '${round.number}',
          () {
            _lockedNotice = null;
            _selectedRound = round.id;
            actions.onSelectRound?.call(round.id);
            _refreshRoundStates();
            _updateRoundInfo();
          },
          onDisabledPressed: round.number > 1
              ? () {
                  _lockedNotice = labels.clearRoundFirst(round.number - 1);
                  _updateRoundInfo();
                }
              : null,
          buttonSize: Vector2(68, 68),
          enabled: snapshot.isRoundUnlocked(stage, round.id),
          assetSize: GameButtonSize.large,
        );
        final path = RoundRouteStyle
            .landmarks[_roundMarkers.length % RoundRouteStyle.landmarks.length];
        final landmark = SpriteComponent(
          sprite: Sprite(
            await game.images.load(path),
            srcSize: path == RoundRouteStyle.landmarks.last
                ? Vector2(
                    RoundRouteStyle.bossFrameWidth,
                    RoundRouteStyle.bossFrameHeight,
                  )
                : null,
          ),
          size: Vector2.all(40),
          anchor: Anchor.center,
          priority: 1,
        );
        marker.add(landmark);
        final stateIcon = RoundStateIconComponent(priority: 2);
        marker.add(stateIcon);
        final detail = addText(
          round.isBoss ? labels.boss : labels.roundNumber(round.number),
          fontSize: AppTypography.titleMediumSize,
        );
        _roundMarkers.add(_RoundMarker(round, marker, detail, stateIcon));
      }
    }
    _refreshRoundStates();
    _backButton = await addButton(
      labels.back,
      () => onNavigate(RpgMenuPage.campaignMap),
      buttonSize: Vector2(156, 58),
    );
    _heroLabel = addText(
      snapshot.selectedHero?.name ?? labels.selectHero,
      fontSize: AppTypography.bodyMediumSize,
    );
    _playButton = await addButton(
      labels.play,
      () => onNavigate(RpgMenuPage.heroLoadout),
      buttonSize: Vector2(186, 62),
      assetSize: GameButtonSize.medium,
      enabled:
          !snapshot.isLoading &&
          snapshot.pendingMutation == null &&
          stage != null &&
          snapshot.isStageUnlocked(stage),
    );
  }

  @override
  void layoutScene() {
    final bounds = contentBounds;
    final scale = uiScale;
    final widthLimit = scale > 1
        ? bounds.width * GameMenuStyle.briefingWidthRatio
        : bounds.width - 24;
    final heightLimit = scale > 1
        ? bounds.height * GameMenuStyle.briefingHeightRatio
        : bounds.height - 16;
    final width = math.min(widthLimit, GameMenuStyle.briefingMaxWidth * scale);
    final height = math.min(
      heightLimit,
      GameMenuStyle.briefingMaxHeight * math.max(1, scale),
    );
    final left = bounds.center.dx - width / 2;
    final top = bounds.center.dy - height / 2;
    final tall = height > 500;
    _panel
      ..size = Vector2(width, height)
      ..position = Vector2(left, top);
    _stageTitle.position = Vector2(left + 32 * scale, top + 36 * scale);
    fitText(
      _stageTitle,
      _stage == null ? labels.loading : labels.stageNumber(_stage!.order),
      width * 0.28,
    );
    _stageName.position = Vector2(
      bounds.center.dx,
      top + (tall ? 68 : 58) * scale,
    );
    fitText(
      _stageName,
      _stage == null ? '' : _stageNameFor(_stage!),
      width - 32 * scale,
    );
    _heroLabel.position = Vector2(
      bounds.center.dx,
      top + (tall ? 110 : 86) * scale,
    );
    fitText(
      _heroLabel,
      snapshot.selectedHero?.name ?? labels.selectHero,
      width - 32 * scale,
    );
    _roundInfo.position = Vector2(
      bounds.center.dx,
      top + (tall ? 142 : 112) * scale,
    );
    _updateRoundInfo(maxWidth: width - 32 * scale);
    final count = _roundMarkers.length;
    _route.points = [];
    const gap = GameMenuStyle.actionGap;
    final markerSize = math.max(
      RoundRouteStyle.minimumNodeSize,
      math.min(
        RoundRouteStyle.maximumNodeSize,
        math.min(
          height * RoundRouteStyle.compactNodeHeightRatio,
          (width - 32 * scale - math.max(0, count - 1) * gap) /
              math.max(1, count),
        ),
      ),
    );
    final routeScale = markerSize / 76;
    final labelScale = math.max(scale, math.min(1.8, markerSize / 88));
    final rowWidth = count * markerSize + math.max(0, count - 1) * gap;
    final infoTopOffset = tall
        ? height * RoundRouteStyle.wideInfoHeightRatio
        : height - RoundRouteStyle.compactInfoBottomInset * scale;
    final routeBottomExtent =
        markerSize / 2 +
        RoundRouteStyle.nodeZigZagDownOffset * routeScale +
        markerSize * RoundRouteStyle.labelGapRatio +
        AppTypography.titleMediumSize * labelScale / 2;
    final preferredRouteCenter =
        height *
        (tall
            ? RoundRouteStyle.wideRouteCenterHeightRatio
            : RoundRouteStyle.compactRouteCenterHeightRatio);
    final markerY =
        top +
        math.min(
          preferredRouteCenter,
          infoTopOffset - routeBottomExtent - 8 * scale,
        );
    _route.roadScale = math.max(
      RoundRouteStyle.minimumRoadWidth / RoundRouteStyle.roadWidth,
      markerSize * RoundRouteStyle.roadWidthRatio / RoundRouteStyle.roadWidth,
    );
    for (var index = 0; index < count; index++) {
      final marker = _roundMarkers[index];
      final x =
          bounds.center.dx -
          rowWidth / 2 +
          markerSize / 2 +
          index * (markerSize + gap);
      final nodeY =
          markerY +
          (index.isOdd
              ? RoundRouteStyle.nodeZigZagDownOffset *
                    routeScale *
                    RoundRouteStyle.nodeZigZagScale
              : RoundRouteStyle.nodeZigZagUpOffset *
                    routeScale *
                    RoundRouteStyle.nodeZigZagScale);
      _route.points.add(Vector2(x, nodeY));
      marker.button.priority = 2;
      marker.detail.priority = 3;
      marker.button
        ..size = Vector2.all(markerSize)
        ..position = Vector2(x, nodeY);
      marker.button.responsiveTextScale = labelScale;
      final landmark = marker.button.children
          .whereType<SpriteComponent>()
          .firstOrNull;
      landmark
        ?..size = Vector2.all(markerSize * .6)
        ..position = Vector2(markerSize / 2, markerSize * .36);
      marker.button.labelOffset = Vector2(0, markerSize * .28);
      final stateSize = math.max(20.0 * scale, markerSize * .22);
      marker.stateIcon
        ..size = Vector2.all(stateSize)
        ..position = Vector2(
          markerSize - stateSize - markerSize * .04,
          markerSize * .04,
        );
      marker.detail.position = Vector2(
        x,
        nodeY + markerSize / 2 + markerSize * RoundRouteStyle.labelGapRatio,
      );
      final detailText = marker.round.isBoss
          ? labels.boss
          : labels.roundNumber(marker.round.number);
      marker.detail.text = font.sanitize(detailText);
      final labelWidth = markerSize + gap - 2 * scale;
      marker.detail.scale = Vector2.all(
        math.min(
          AppTypography.bitmapScale(
            AppTypography.titleMediumSize,
            responsiveScale: labelScale,
          ),
          labelWidth / math.max(1, marker.detail.width),
        ),
      );
    }
    final bossY = top + infoTopOffset;
    final bossCenter = tall ? bounds.center.dx : left + width / 4;
    _bossName.position = Vector2(bossCenter, bossY);
    fitText(
      _bossName,
      _bossName.text.replaceAll('\n', ' '),
      tall ? width - 96 * scale : width / 2 - 48 * scale,
    );
    _bossPreview
      ?..size = Vector2.all((tall ? 72 : 40) * scale)
      ..position = Vector2(
        math.max(
          left + 24 * scale,
          bossCenter - _bossName.width * _bossName.scale.x / 2 - 32 * scale,
        ),
        bossY,
      );
    _rewardsTitle.position = Vector2(
      tall ? bounds.center.dx : left + width * 0.75,
      bossY + (tall ? 48 * scale : 0),
    );
    _rewardsTitle.text = tall ? font.sanitize(labels.rewards) : '';
    for (var index = 0; index < _rewardLines.length; index++) {
      final rewardWidth = tall ? width - 32 * scale : width / 2 - 24 * scale;
      final itemWidth = rewardWidth / math.max(1, _rewardLines.length);
      _rewardLines[index].position = Vector2(
        left +
            (tall ? 16 * scale : width / 2 + 8 * scale) +
            itemWidth * (index + 0.5),
        bossY +
            (tall ? 82 * scale : RoundRouteStyle.compactRewardLineGap * scale),
      );
      fitText(
        _rewardLines[index],
        _rewardLabel(_stage!.rewards[index]),
        itemWidth - 8 * scale,
      );
    }
    _positionCurrentArrow();
    final actionWidth = (width - gap) / 2;
    final buttons = [_backButton, _playButton];
    for (var index = 0; index < buttons.length; index++) {
      buttons[index]
        ..size = Vector2(
          actionWidth,
          math.max(
            GameMenuStyle.actionHeight,
            GameMenuStyle.actionHeight * scale,
          ),
        )
        ..position = Vector2(
          left + index * (actionWidth + gap),
          top + height - GameMenuStyle.footerHeight * scale,
        )
        ..anchor = Anchor.topLeft;
    }
  }

  @override
  void applySnapshot(RpgMenuSnapshot value) {
    super.applySnapshot(value);
    if (!isLoaded) return;
    final stage = _stage;
    if (stage != null) {
      _selectedRound = _resolveSelectedRoundId(stage, value);
    }
    _playButton.enabled =
        !value.isLoading &&
        value.pendingMutation == null &&
        stage != null &&
        value.isStageUnlocked(stage);
    _refreshRoundStates();
    _updateRoundInfo();
    _positionCurrentArrow();
  }

  String? _resolveSelectedRoundId(
    CampaignStageModel stage,
    RpgMenuSnapshot state,
  ) {
    final requested = state.selectedRoundId;
    if (requested != null &&
        stage.rounds.any((r) => r.id == requested) &&
        state.isRoundUnlocked(stage, requested)) {
      return requested;
    }
    return stage.rounds
            .where((r) => !state.clearedRoundIds.contains(r.id))
            .firstOrNull
            ?.id ??
        stage.rounds.firstOrNull?.id;
  }

  void _positionCurrentArrow() {
    final stage = _stage;
    if (stage == null || _roundMarkers.isEmpty) {
      _currentArrow.text = '';
      return;
    }
    final activeId =
        stage.rounds
            .where((r) => !snapshot.clearedRoundIds.contains(r.id))
            .firstOrNull
            ?.id ??
        _selectedRound;
    final activeMarker = _roundMarkers
        .where((m) => m.round.id == activeId)
        .firstOrNull;
    if (activeMarker == null) {
      _currentArrow.text = '';
      return;
    }
    _currentArrow
      ..text = 'v'
      ..scale = Vector2.all(
        AppTypography.bitmapScale(
          AppTypography.titleLargeSize,
          responsiveScale: math.min(1.8, activeMarker.button.width / 88),
        ),
      )
      ..position = Vector2(
        activeMarker.button.position.x,
        activeMarker.button.position.y - activeMarker.button.height / 2 - 10,
      );
  }

  void _updateRoundInfo({double? maxWidth}) {
    final stage = _stage;
    final text = _lockedNotice ?? _selectedRoundSummary(stage);
    final fitWidth = maxWidth ?? math.max(120.0, _panel.width - 32);
    fitText(_roundInfo, text, fitWidth);
  }

  String _selectedRoundSummary(CampaignStageModel? stage) {
    if (stage == null) return '';
    final round =
        stage.rounds.where((r) => r.id == _selectedRound).firstOrNull ??
        stage.rounds.firstOrNull;
    if (round == null) return '';
    final prefix = round.isBoss
        ? labels.boss
        : labels.roundNumber(round.number);
    final enemies = round.encounters
        .map(
          (e) => '${e.count}x ${stage.enemyById(e.enemyId)?.name ?? e.enemyId}',
        )
        .join(', ');
    return enemies.isEmpty ? prefix : '$prefix: $enemies';
  }

  void _refreshRoundStates() {
    final stage = _stage;
    if (stage == null) return;
    for (final marker in _roundMarkers) {
      final cleared =
          snapshot.isStageCleared(stage) ||
          snapshot.clearedRoundIds.contains(marker.round.id);
      marker.button
        ..enabled = snapshot.isRoundUnlocked(stage, marker.round.id)
        ..selected = marker.round.id == _selectedRound
        ..label = '${marker.round.number}';
      marker.stateIcon
        ..isLocked = !snapshot.isRoundUnlocked(stage, marker.round.id)
        ..isCleared = cleared;
    }
  }

  String _rewardLabel(RewardModel reward) => switch (reward.type) {
    RewardType.gold => '${labels.gold}: ${reward.amount}',
    RewardType.sp => '${labels.statusPoints}: ${reward.amount}',
    RewardType.unknown => '${labels.rewards}: ${reward.amount}',
  };

  String _stageNameFor(CampaignStageModel stage) =>
      stage.id == 'stage_1' ? labels.forestOutskirts : stage.name;
}

class _RoundMarker {
  const _RoundMarker(this.round, this.button, this.detail, this.stateIcon);

  final StageRoundModel round;
  final AssetButtonComponent button;
  final TextComponent<SpriteFontRenderer> detail;
  final RoundStateIconComponent stateIcon;
}

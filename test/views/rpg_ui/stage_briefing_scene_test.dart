import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flame/text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/data/models/campaign_stage_model.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';
import 'package:gunwave/views/rpg_ui/components/round_state_icon_component.dart';
import 'package:gunwave/views/rpg_ui/scenes/hero_loadout_scene.dart';
import 'package:gunwave/views/rpg_ui/scenes/stage_briefing_scene.dart';

import 'rpg_menu_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithGame(
    'Stage Briefing shows five distinct round markers and a boss finale',
    () => testRpgMenuGame(initialPage: RpgMenuPage.stageBriefing),
    (game) async {
      await game.ready();
      final briefing = activeRpgMenuScene(game) as StageBriefingScene;
      final buttons = briefing.children
          .whereType<AssetButtonComponent>()
          .toList();
      expect(buttons, hasLength(7));
      final play = buttons.singleWhere((b) => b.label == 'Play');
      final markers = buttons
          .where((b) => RegExp(r'^[1-5]$').hasMatch(b.label))
          .toList();
      expect(markers.first.enabled, isTrue);
      expect(markers.skip(1).every((b) => !b.enabled), isTrue);
      expect(markers.map((button) => button.label), ['1', '2', '3', '4', '5']);
      expect(
        markers.first.children
            .whereType<RoundStateIconComponent>()
            .single
            .isLocked,
        isFalse,
      );
      expect(
        markers[1].children
            .whereType<RoundStateIconComponent>()
            .single
            .isLocked,
        isTrue,
      );
      expect(play.enabled, isTrue);
      expect(buttons.any((button) => button.label == 'Select Hero'), isFalse);
      expect(buttons.any((button) => button.label == 'Start Round'), isFalse);
      final text = briefing.children
          .whereType<TextComponent<SpriteFontRenderer>>()
          .map((component) => component.text);
      expect(text, contains('Gold: 100'));
      expect(text, contains('Boss: Elder Torch'));
      for (final viewport in [
        Vector2(640, 360),
        Vector2(1280, 720),
        Vector2(1920, 1080),
      ]) {
        game.onGameResize(viewport);
        for (final marker in markers) {
          expect(marker.position.x - marker.width / 2, greaterThanOrEqualTo(0));
          expect(
            marker.position.x + marker.width / 2,
            lessThanOrEqualTo(viewport.x),
          );
          expect(
            marker.position.y - marker.height / 2,
            greaterThanOrEqualTo(0),
          );
          expect(
            marker.position.y + marker.height / 2,
            lessThanOrEqualTo(viewport.y),
          );
        }
      }
    },
  );

  testWithGame(
    'Play opens hero selection and Start Round launches the selected hero',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.stageBriefing,
      actions: testRpgMenuActions(
        onLaunchStage: (stage, hero) {
          expect(stage.id, 'stage_1');
          expect(hero.id, 'hero_blue');
        },
      ),
    ),
    (game) async {
      await game.ready();
      final briefing = activeRpgMenuScene(game) as StageBriefingScene;
      final play = briefing.children
          .whereType<AssetButtonComponent>()
          .singleWhere((button) => button.label == 'Play');
      _tap(play, game);
      await game.ready();

      final loadout = activeRpgMenuScene(game) as HeroLoadoutScene;
      final startRound = loadout.children
          .whereType<AssetButtonComponent>()
          .singleWhere((button) => button.label == 'Start Round');
      _tap(startRound, game);
    },
  );

  testWithGame(
    'Stage Briefing marks cleared rounds with a check instead of a plus',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.stageBriefing,
      snapshot: testRpgMenuSnapshot(clearedRoundIds: const {'stage_1_round_1'}),
    ),
    (game) async {
      await game.ready();
      final briefing = activeRpgMenuScene(game) as StageBriefingScene;
      final firstRound = briefing.children
          .whereType<AssetButtonComponent>()
          .singleWhere((button) => button.label == '1');
      final state = firstRound.children
          .whereType<RoundStateIconComponent>()
          .single;

      expect(firstRound.label, '1');
      expect(state.isCleared, isTrue);
      expect(state.isLocked, isFalse);
    },
  );

  testWithGame(
    'Stage Briefing uses the barrel idle cell at its native frame size',
    () => testRpgMenuGame(
      initialPage: RpgMenuPage.stageBriefing,
      snapshot: testRpgMenuSnapshot(stages: [_testBarrelStage()]),
    ),
    (game) async {
      await game.ready();
      final briefing = activeRpgMenuScene(game) as StageBriefingScene;
      final preview = briefing.children
          .whereType<SpriteAnimationComponent>()
          .single;
      final frame = preview.animation!.frames.single.sprite;

      expect(frame.srcPosition, Vector2(0, 256));
      expect(frame.srcSize, Vector2.all(128));
    },
  );

  testWithGame(
    'Stage Briefing shows round summary and locked prerequisite on tap',
    () => testRpgMenuGame(initialPage: RpgMenuPage.stageBriefing),
    (game) async {
      await game.ready();
      final briefing = activeRpgMenuScene(game) as StageBriefingScene;
      List<String> texts() => briefing.children
          .whereType<TextComponent<SpriteFontRenderer>>()
          .map((c) => c.text)
          .toList();
      expect(texts(), contains('Round 1: 1x Elder Torch'));
      expect(texts(), contains('v'));
      final locked = briefing.children
          .whereType<AssetButtonComponent>()
          .firstWhere((b) => b.label == '2');
      locked.onTapDown(
        TapDownEvent(1, game, TapDownDetails(globalPosition: Offset.zero)),
      );
      locked.onTapUp(
        TapUpEvent(
          1,
          game,
          TapUpDetails(
            globalPosition: Offset.zero,
            kind: PointerDeviceKind.touch,
          ),
        ),
      );
      expect(texts(), contains('Clear Round 1 first'));
    },
  );
}

void _tap(AssetButtonComponent button, FlameGame game) {
  button.onTapDown(
    TapDownEvent(1, game, TapDownDetails(globalPosition: Offset.zero)),
  );
  button.onTapUp(
    TapUpEvent(
      1,
      game,
      TapUpDetails(globalPosition: Offset.zero, kind: PointerDeviceKind.touch),
    ),
  );
}

CampaignStageModel _testBarrelStage() {
  final stage = testCampaignStage();
  return stage.copyWith(
    enemies: [stage.enemies.single.copyWith(filename: 'barrel_blue')],
  );
}

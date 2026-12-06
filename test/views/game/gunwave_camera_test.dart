import 'package:gunwave/views/game/combat/combatant.dart';
import 'package:gunwave/views/game/combat/combat_feedback_controller.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/data/constants/game/game_constants.dart';
import 'package:gunwave/data/constants/game/game_play_mode.dart';
import 'package:gunwave/data/data_sources/local/campaign_content_data_source.dart';
import 'package:gunwave/data/models/character_model.dart';
import 'package:gunwave/repositories/campaign_repository.dart';
import 'package:gunwave/views/game/gunwave.dart';
import 'package:gunwave/views/game/components/sub_components/attack_button.dart';
import 'package:gunwave/views/game/ui/components/combat_hud_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';

import 'ui/campaign_ui_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('campaign camera centers the hero in the viewport', () async {
    final stage = await CampaignRepository(AssetCampaignContentDataSource())
        .getStage('stage_1');
    final originalPrefix = Flame.images.prefix;
    var clearedRuns = 0;
    final game = Gunwave(
      _TestWidgetRef(),
      campaignStage: stage,
      roundId: stage.rounds.first.id,
      gameCharacters: const CharacterModel(
        filename: 'warrior_blue',
        hp: 100,
        str: 10,
        agi: 100,
      ),
      playMode: GamePlayMode.joystick,
      onStageCompleted: (success) {
        if (success) clearedRuns++;
      },
      campaignUiLabels: testCampaignUiLabels(),
      safeAreaInsets: EdgeInsets.zero,
    );

    game.onGameResize(Vector2(844, 390));
    try {
      // ignore: invalid_use_of_internal_member
      await game.load();
      // ignore: invalid_use_of_internal_member
      game.mount();
      await game.ready();
      game.update(GameConstants.refreshRate * 2);

      expect(game.stage!.roundDirector!.rounds, hasLength(1));
      expect(game.stage!.currentRound!.id, stage.rounds.first.id);
      expect(game.camera.viewfinder.anchor, Anchor.center);
      expect(
        game.camera.viewfinder.position.x,
        closeTo(game.character.combatCenter.x, 0.001),
      );
      expect(
        game.camera.viewfinder.position.y,
        closeTo(game.character.combatCenter.y, 0.001),
      );
      final centerBefore = game.character.combatCenter.clone();
      final hudBefore = game.camera.viewport.children
          .whereType<CombatHudComponent>()
          .single
          .position
          .clone();
      game.onCombatImpact(
        CombatImpact(
          damage: const Damage(1, source: DamageSource.melee),
          amount: 1,
          position: centerBefore,
          player: false,
          lethal: false,
        ),
      );
      game.update(.020);
      expect(game.combatFeedback.stopRemaining, greaterThan(0));
      expect(game.character.combatCenter, centerBefore);
      expect(
        game.camera.viewport.children
            .whereType<CombatHudComponent>()
            .single
            .position,
        hudBefore,
      );
      game.update(.020);
      expect(game.combatFeedback.stopRemaining, 0);
      expect(game.accoumulatedTime, lessThan(GameConstants.refreshRate));
      game.updateSafeAreaInsets(const EdgeInsets.fromLTRB(24, 30, 12, 20));
      game.onGameResize(Vector2(1280, 720));
      await game.ready();
      final attack = game.camera.viewport.children
          .whereType<AttachButton>()
          .single;
      expect(attack.x + attack.width, lessThanOrEqualTo(1280 - 12));
      expect(attack.y + attack.height, lessThanOrEqualTo(720 - 20));
      expect(game.joystick.margin!.left, greaterThanOrEqualTo(24));
      final hud = game.camera.viewport.children
          .whereType<CombatHudComponent>()
          .single;
      expect(
        hud.children.whereType<AssetPanelComponent>().first.x,
        greaterThanOrEqualTo(24),
      );
      final counter = _SimulationCounter();
      game.add(counter);
      await game.ready();
      game.update(1.2);
      expect(
        counter.steps,
        inInclusiveRange(1, Gunwave.maxSimulationStepsPerFrame),
      );
      expect(game.accoumulatedTime, lessThan(GameConstants.refreshRate));

      counter.steps = 0;
      counter.onStep = () {
        game.onCombatImpact(
          CombatImpact(
            damage: const Damage(1, source: DamageSource.ability),
            amount: 1,
            position: game.character.combatCenter,
            player: false,
            lethal: false,
          ),
        );
      };
      game.update(GameConstants.refreshRate * 3);
      expect(counter.steps, 1);
      expect(game.combatFeedback.stopRemaining, greaterThan(0));
      expect(game.accoumulatedTime, lessThan(GameConstants.refreshRate));
      counter.onStep = null;

      for (final monster in game.stage!.monsters) {
        monster.hp = 0;
      }
      for (var frame = 0; frame < 90; frame++) {
        game.update(GameConstants.refreshRate);
      }
      expect(clearedRuns, 1);
      expect(game.stage!.currentRound!.id, stage.rounds.first.id);
    } finally {
      game.onRemove();
      Flame.images.prefix = originalPrefix;
      Flame.images.clearCache();
    }
  });
}

class _SimulationCounter extends Component {
  int steps = 0;
  void Function()? onStep;

  @override
  void update(double dt) {
    if (dt <= 0) return;
    steps++;
    onStep?.call();
  }
}

class _TestWidgetRef implements WidgetRef {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

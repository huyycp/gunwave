import 'dart:async';
import 'dart:ui';

import 'package:gunwave/data/constants/game/game_hud_style.dart';
import 'package:gunwave/views/game/combat/combat_feedback_audio.dart';
import 'package:gunwave/views/game/combat/status_effect.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/combat/combatant.dart';
import 'package:gunwave/views/game/combat/combat_feedback_controller.dart';

class _FakePool implements CombatSoundPool {
  int plays = 0;
  int disposes = 0;
  final pending = <Completer<void>>[];

  void finish() {
    for (final voice in pending) {
      voice.complete();
    }
    pending.clear();
  }

  @override
  Future<void> start() async {
    plays++;
    final voice = Completer<void>();
    pending.add(voice);
    await voice.future;
  }

  @override
  Future<void> dispose() async {
    disposes++;
    finish();
  }
}

void main() {
  CombatImpact hit({
    Object? group,
    bool player = false,
    DamageSource source = DamageSource.ability,
  }) => CombatImpact(
    damage: Damage(10, source: source, group: group),
    amount: 10,
    position: Vector2.zero(),
    player: player,
    lethal: false,
  );
  test(
    'effect snapshots retain immutable seconds and charges across updates',
    () {
      final effects = StatusEffectController();
      effects.add(StatusEffect(key: 'shield', duration: .1));
      effects.add(StatusEffect(key: 'power', charges: 3));
      final snapshot = effects.activeEffects;
      effects.update(.2);
      expect(snapshot.singleWhere((e) => e.key == 'shield').remaining, .1);
      expect(effects.activeEffects.map((e) => e.key), ['power']);
      expect(() => snapshot.clear(), throwsUnsupportedError);
      effects.consumeAttackMultiplier();
      expect(snapshot.singleWhere((e) => e.key == 'power').charges, 3);
      expect(effects.activeEffects.single.charges, 2);
    },
  );

  test('HUD effect snapshots are reused within a displayed second', () {
    final effects = StatusEffectController();
    effects.add(StatusEffect(key: 'shield', duration: 2.8));
    final first = effects.displayEffects;
    effects.update(.2);
    expect(effects.displayEffects, same(first));
    effects.update(.7);
    expect(effects.displayEffects, isNot(same(first)));
    expect(effects.displayEffects.single.remaining?.ceil(), 2);
    effects.clear();
    expect(effects.displayEffects, isEmpty);
  });

  test(
    'one area cast requests one cue and freeze rather than one per target',
    () {
      final feedback = CombatFeedbackController();
      var cues = 0;
      feedback.onCue = (_) => cues++;
      final cast = Object();
      for (var i = 0; i < 10; i++) {
        feedback.accept(hit(group: cast));
      }
      expect(cues, 1);
      expect(feedback.stopRemaining, CombatFeedbackController.heavyPause);
    },
  );
  test('freeze consumes elapsed time without later simulation catch-up', () {
    final feedback = CombatFeedbackController();
    feedback.accept(hit());
    expect(feedback.consumeFreeze(.020), 0);
    expect(feedback.consumeFreeze(.100), closeTo(.053, .000001));
    expect(feedback.stopRemaining, 0);
    expect(feedback.consumeFreeze(.016), .016);
  });
  test(
    'periodic hits, disabled pause and reduced shake remain unobtrusive',
    () {
      final feedback = CombatFeedbackController();
      expect(feedback.accept(hit(source: DamageSource.fire)), isFalse);
      expect(feedback.stopRemaining, 0);
      feedback.hitPauseEnabled = false;
      feedback.shakeScale = 0;
      feedback.accept(hit(player: true));
      expect(feedback.consumeFreeze(.016), .016);
      expect(feedback.shakeOffset, Vector2.zero());
    },
  );
  test(
    'rapid independent impacts respect the rolling pause budget and reset',
    () {
      final feedback = CombatFeedbackController();
      var frozen = 0.0;
      for (var i = 0; i < 10; i++) {
        feedback.accept(hit(group: Object()));
        final remaining = feedback.consumeFreeze(.01);
        frozen += .01 - remaining;
        feedback.update(.01);
      }
      expect(
        frozen,
        lessThanOrEqualTo(CombatFeedbackController.maxPausePerWindow + .000001),
      );
      feedback.reset();
      expect(feedback.stopRemaining, 0);
      expect(feedback.shakeOffset, Vector2.zero());
    },
  );

  test('combat audio caps concurrent voices, respects mute, handles load errors, and disposes pools', () async {
    final pools = <CombatSoundCue, _FakePool>{};
    final audio = CombatFeedbackAudio(
      loader: (cue) async {
        if (cue == CombatSoundCue.heroHurt) {
          throw StateError('Simulated asset failure');
        }
        return pools[cue] = _FakePool();
      },
    );
    await audio.preload();
    // Failed cue does not prevent other cues or throw into combat.
    audio.playCue(CombatSoundCue.heroHurt);

    audio.enabled = false;
    audio.playCue(CombatSoundCue.hitLight);
    expect(pools[CombatSoundCue.hitLight]!.plays, 0);

    audio.enabled = true;
    for (var i = 0; i < 8; i++) {
      audio.playCue(CombatSoundCue.hitLight);
    }
    expect(
      pools[CombatSoundCue.hitLight]!.plays,
      CombatFeedbackAudio.maxConcurrentVoices,
    );
    pools[CombatSoundCue.hitLight]!.finish();
    await Future<void>.delayed(Duration.zero);
    expect(audio.activeVoiceCount, 0);

    // Ten AoE targets share one cue through CombatFeedbackController grouping.
    final feedback = CombatFeedbackController()..onCue = audio.playImpact;
    final cast = Object();
    for (var i = 0; i < 10; i++) {
      feedback.accept(hit(group: cast));
    }
    expect(pools[CombatSoundCue.hitHeavy]!.plays, 1);

    await audio.dispose();
    expect(pools.values.every((p) => p.disposes == 1), isTrue);
  });

  test('CombatHitReaction recoils away from origin across unflipped and flipped actors', () {
    final reaction = CombatHitReaction();
    // Attacker to the left (x=0), target at x=100, unflipped (scaleX=1) -> +recoil in local X.
    reaction.trigger(
      origin: Vector2(0, 0),
      targetCenter: Vector2(100, 0),
      scaleX: 1,
    );
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();
    reaction.render(
      canvas,
      paint,
      reduceMotion: false,
      drawBody: () {
        expect(
          canvas.getTransform()[12],
          closeTo(GameHudStyle.damageRecoilPixels, 0.001),
        );
      },
    );
    recorder.endRecording().dispose();

    // Same attacker to the left, target flipped (scaleX=-1) -> -recoil in local X (still right in world).
    reaction.trigger(
      origin: Vector2(0, 0),
      targetCenter: Vector2(100, 0),
      scaleX: -1,
    );
    final flippedRecorder = PictureRecorder();
    final flippedCanvas = Canvas(flippedRecorder);
    reaction.render(
      flippedCanvas,
      paint,
      reduceMotion: false,
      drawBody: () {
        expect(
          flippedCanvas.getTransform()[12],
          closeTo(-GameHudStyle.damageRecoilPixels, 0.001),
        );
      },
    );
    flippedRecorder.endRecording().dispose();
  });
}

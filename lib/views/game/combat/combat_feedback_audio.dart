import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:gunwave/views/game/combat/combat_feedback_controller.dart';

enum CombatSoundCue {
  swing('swing.wav'),
  hitLight('hit_light.wav'),
  hitHeavy('hit_heavy.wav'),
  heroHurt('hero_hurt.wav');

  const CombatSoundCue(this.asset);
  final String asset;
}

/// Thin pool contract so audio playback and disposal remain unit-testable.
abstract interface class CombatSoundPool {
  /// Completes when playback ends or the pool is disposed.
  Future<void> start();
  Future<void> dispose();
}

class _FlameCombatSoundPool implements CombatSoundPool {
  _FlameCombatSoundPool(this.asset);

  final String asset;
  final List<AudioPlayer> _idle = [];
  final Set<Future<void>> _playing = {};
  final Completer<void> _closing = Completer<void>();

  Future<AudioPlayer> _createPlayer() async {
    final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
    try {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(asset));
      return player;
    } catch (_) {
      await player.dispose();
      rethrow;
    }
  }

  Future<void> preload() async => _idle.add(await _createPlayer());

  @override
  Future<void> start() async {
    if (_closing.isCompleted) return;
    final playback = _play();
    _playing.add(playback);
    try {
      await playback;
    } finally {
      _playing.remove(playback);
    }
  }

  Future<void> _play() async {
    final player = _idle.isEmpty ? await _createPlayer() : _idle.removeLast();
    var reusable = false;
    StreamSubscription<void>? subscription;
    try {
      if (_closing.isCompleted) return;
      final completed = Completer<void>();
      subscription = player.onPlayerComplete.listen(
        (_) {
          if (!completed.isCompleted) completed.complete();
        },
        onError: (Object error, StackTrace stack) {
          if (!completed.isCompleted) completed.completeError(error, stack);
        },
      );
      final completion = Future.any([completed.future, _closing.future]);
      await Future.wait([player.resume(), completion], eagerError: true);
      reusable = !_closing.isCompleted;
    } finally {
      await subscription?.cancel();
      if (reusable && !_closing.isCompleted) {
        _idle.add(player);
      } else {
        await player.dispose();
      }
    }
  }

  @override
  Future<void> dispose() async {
    if (_closing.isCompleted) return;
    _closing.complete();
    await Future.wait(
      _playing.map((playback) => playback.catchError((Object _) {})).toList(),
    );
    await Future.wait(_idle.map((player) => player.dispose()));
    _idle.clear();
  }
}

typedef CombatPoolLoader = Future<CombatSoundPool> Function(CombatSoundCue cue);

/// Preloads short impact cues, caps concurrent voices, and swallows platform load failures.
class CombatFeedbackAudio {
  CombatFeedbackAudio({CombatPoolLoader? loader})
    : _loader = loader ?? _defaultLoader;

  static const int maxConcurrentVoices = 4;

  static Future<CombatSoundPool> _defaultLoader(CombatSoundCue cue) async {
    final pool = _FlameCombatSoundPool(cue.asset);
    await pool.preload();
    return pool;
  }

  final CombatPoolLoader _loader;
  final Map<CombatSoundCue, CombatSoundPool> _pools = {};
  int _activeVoices = 0;
  bool enabled = true;
  bool _disposed = false;
  Future<void>? _preloadFuture;

  int get activeVoiceCount => _activeVoices;

  /// Prewarms all combat cues once; failed loads leave that cue silently disabled.
  Future<void> preload() {
    if (_disposed) return Future.value();
    return _preloadFuture ??= _preloadAll();
  }

  Future<void> _preloadAll() async {
    await Future.wait(
      CombatSoundCue.values.map((cue) async {
        try {
          final pool = await _loader(cue);
          if (_disposed) {
            await pool.dispose();
            return;
          }
          _pools[cue] = pool;
        } catch (_) {
          // Leave combat playable and silent when audio assets/plugins are unavailable.
        }
      }),
    );
  }

  void playImpact(CombatImpact impact) {
    if (impact.periodic) return;
    final cue = impact.player
        ? CombatSoundCue.heroHurt
        : impact.heavy
        ? CombatSoundCue.hitHeavy
        : CombatSoundCue.hitLight;
    playCue(cue);
  }

  void playCue(CombatSoundCue cue) {
    if (_disposed || !enabled) return;
    if (_activeVoices >= maxConcurrentVoices) return;
    final pool = _pools[cue];
    if (pool == null) return;
    _activeVoices++;
    unawaited(_play(pool));
  }

  Future<void> _play(CombatSoundPool pool) async {
    try {
      await pool.start();
    } catch (_) {
      // Audio failures must not interrupt combat.
    } finally {
      _activeVoices--;
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    final pools = _pools.values.toList();
    _pools.clear();
    await Future.wait(pools.map((p) => p.dispose().catchError((Object _) {})));
    await _preloadFuture;
  }
}

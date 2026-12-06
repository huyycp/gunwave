import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:gunwave/data/constants/game/game_effect.dart';
import 'package:gunwave/data/constants/game/game_hud_style.dart';

/// Shows a brief directional pixel burst where accepted damage lands.
class HitImpact extends PositionComponent with HasGameRef<FlameGame> {
  /// Creates a one-shot impact centered on the supplied combat position.
  HitImpact({
    required Vector2 origin,
    required double width,
    required double height,
    this.direction,
    this.heavy = false,
    this.player = false,
    this.periodic = false,
    this.lethal = false,
    this.reduceMotion = false,
  }) : super(
         position: origin.clone(),
         size: Vector2(width, height),
         anchor: Anchor.center,
         priority: 90,
       );

  final Vector2? direction;
  final bool heavy, player, periodic, lethal, reduceMotion;
  static const duration = .12;
  static const maxVisible = 32;
  static const sparkSize = 4.0;
  static const flashExtent = .64;
  static const flashFillOpacity = .2;
  static const flashFrameOpacity = .7;
  static const sparkCount = 4;
  static const sparkInitialReach = .28;
  static const sparkReachGrowth = .28;
  static final _visible = Expando<int>();

  final Paint _paint = Paint()..isAntiAlias = false;
  Component? _owner;
  double _elapsed = 0;
  bool _usesSprite = false;

  double get _angle =>
      direction == null ||
          !direction!.x.isFinite ||
          !direction!.y.isFinite ||
          direction!.length2 == 0
      ? 0
      : math.atan2(direction!.y, direction!.x);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final path = GameEffects.hitImpact.path;
    final key = path.startsWith(game.images.prefix)
        ? path.substring(game.images.prefix.length)
        : path;
    final image = await game.images.load(key);
    final animation = SpriteAnimation.fromFrameData(
      image,
      SpriteAnimationData.sequenced(
        amount: GameHudStyle.hitImpactFrameCount,
        amountPerRow: GameHudStyle.hitImpactFrameCount,
        stepTime: GameHudStyle.hitImpactFrameDuration,
        textureSize: Vector2(
          GameHudStyle.hitImpactFrameWidth,
          GameHudStyle.hitImpactFrameHeight,
        ),
        loop: false,
      ),
    );
    final width = math.min(size.x, size.y) * GameHudStyle.hitImpactSpriteScale;
    final spriteSize = Vector2(
      width,
      width *
          GameHudStyle.hitImpactFrameHeight /
          GameHudStyle.hitImpactFrameWidth,
    );
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none
      ..color = Colors.white.withValues(
        alpha: periodic ? GameHudStyle.hitImpactPeriodicOpacity : 1,
      )
      ..colorFilter = ColorFilter.mode(
        player ? GameHudStyle.damageTaken : Colors.white,
        BlendMode.modulate,
      );
    final position = Vector2(size.x / 2, size.y / 2);
    if (reduceMotion) {
      await add(
        SpriteComponent(
          sprite: animation.frames[2].sprite,
          size: spriteSize,
          position: position,
          angle: _angle,
          anchor: Anchor.center,
          paint: paint,
        ),
      );
    } else {
      await add(
        SpriteAnimationComponent(
          animation: animation,
          size: spriteSize,
          position: position,
          angle: _angle,
          anchor: Anchor.center,
          paint: paint,
        ),
      );
    }
    _usesSprite = true;
  }

  /// Adds bounded feedback to [world], ignoring missing or invalid hit bounds.
  static void show(
    Component? world,
    Vector2 origin, {
    required double width,
    required double height,
    Vector2? direction,
    bool heavy = false,
    bool player = false,
    bool periodic = false,
    bool lethal = false,
    bool reduceMotion = false,
  }) {
    if (world == null ||
        !origin.x.isFinite ||
        !origin.y.isFinite ||
        !width.isFinite ||
        !height.isFinite ||
        width <= 0 ||
        height <= 0) {
      return;
    }
    final count = _visible[world] ?? 0;
    if (count >= maxVisible) return;
    _visible[world] = count + 1;
    world.add(
      HitImpact(
        origin: origin,
        width: width,
        height: height,
        direction: direction,
        heavy: heavy,
        player: player,
        periodic: periodic,
        lethal: lethal,
        reduceMotion: reduceMotion,
      ).._owner = world,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (_usesSprite) return;
    final progress = (_elapsed / duration).clamp(0.0, 1.0);
    final alpha = flashFrameOpacity * (1 - progress) * (periodic ? .4 : 1);
    final color = player
        ? GameHudStyle.damageTaken
        : heavy
        ? GameHudStyle.damageDealt
        : Colors.white;
    final center = Offset(size.x / 2, size.y / 2);
    final flash = Rect.fromLTRB(
      _snap(size.x * (1 - flashExtent) / 2),
      _snap(size.y * (1 - flashExtent) / 2),
      _snap(size.x * (1 + flashExtent) / 2),
      _snap(size.y * (1 + flashExtent) / 2),
    );

    _paint
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: alpha * flashFillOpacity);
    canvas.drawRect(flash, _paint);

    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = sparkSize
      ..color = color.withValues(alpha: alpha);
    canvas.drawRect(flash, _paint);

    _paint.style = PaintingStyle.fill;
    final reach =
        math.min(size.x, size.y) *
        (sparkInitialReach + progress * sparkReachGrowth) *
        (heavy ? 1.5 : 1);
    final count = heavy || lethal ? 10 : 6;
    final heading = direction == null || direction!.length2 == 0
        ? 0.0
        : math.atan2(direction!.y, direction!.x);
    for (var i = 0; i < count; i++) {
      final angle = direction == null
          ? math.pi * 2 * i / count
          : heading + (i / (count - 1) - .5) * math.pi;
      final point = Offset(
        _snap(center.dx + math.cos(angle) * reach),
        _snap(center.dy + math.sin(angle) * reach),
      );
      canvas.drawRect(
        Rect.fromCenter(center: point, width: sparkSize, height: sparkSize),
        _paint,
      );
    }
  }

  double _snap(double coordinate) =>
      ((coordinate / sparkSize).round() * sparkSize).toDouble();

  @override
  void onRemove() {
    final owner = _owner;
    if (owner != null) {
      _visible[owner] = (_visible[owner] ?? 1) - 1;
      _owner = null;
    }
    super.onRemove();
  }
}

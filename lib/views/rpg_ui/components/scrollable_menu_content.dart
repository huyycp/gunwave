import 'dart:ui';

import 'package:gunwave/data/constants/game/game_hud_style.dart';

import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';

/// Clipping applies to both rendering and event traversal.
class ScrollableMenuContent extends ClipComponent with DragCallbacks {
  ScrollableMenuContent({this.horizontal = false})
    : super.rectangle(priority: 1) {
    add(content);
  }
  static const dragThreshold = 8.0;
  static const friction = 10.0;
  final bool horizontal;
  final content = PositionComponent();
  double extent = 0;
  double _offset = 0;
  double _travel = 0;
  double _velocity = 0;
  bool _dragging = false;
  double get offset => _offset;
  double get maxOffset => math.max(0, extent - (horizontal ? width : height));

  void scrollTo(double value) {
    _offset = value.clamp(0, maxOffset).toDouble();
    content.position = horizontal ? Vector2(-_offset, 0) : Vector2(0, -_offset);
  }

  void scrollBy(double delta) {
    _velocity = 0;
    scrollTo(_offset + delta);
  }

  void ensureVisible(PositionComponent item) {
    final start = horizontal
        ? item.x - item.width * item.anchor.x
        : item.y - item.height * item.anchor.y;
    final end = start + (horizontal ? item.width : item.height);
    final viewport = horizontal ? width : height;
    if (start < offset) scrollTo(start);
    if (end > offset + viewport) scrollTo(end - viewport);
  }

  final _scrollPaint = Paint()
    ..color = GameHudStyle.abilityGlyphOutline
    ..isAntiAlias = false;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (maxOffset <= 0) return;
    const thickness = 3.0;
    final viewport = horizontal ? width : height;
    final thumb = math.max(16.0, viewport * viewport / extent);
    final start = offset / maxOffset * (viewport - thumb);
    canvas.drawRect(
      horizontal
          ? Rect.fromLTWH(start, height - thickness, thumb, thickness)
          : Rect.fromLTWH(width - thickness, start, thickness, thumb),
      _scrollPaint,
    );
  }

  @override
  Iterable<Component> componentsAtLocation<T>(
    T locationContext,
    List<T>? nestedContexts,
    T? Function(CoordinateTransform, T) transformContext,
    bool Function(Component, T) checkContains,
  ) sync* {
    if (locationContext is Vector2 && !containsLocalPoint(locationContext)) {
      return;
    }
    yield* super.componentsAtLocation(
      locationContext,
      nestedContexts,
      transformContext,
      checkContains,
    );
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragging = true;
    _travel = 0;
    _velocity = 0;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    final delta = horizontal ? event.localDelta.x : event.localDelta.y;
    if (!delta.isFinite) return;
    _travel += delta.abs();
    if (_travel < dragThreshold) return;
    for (final button
        in content.descendants().whereType<AssetButtonComponent>()) {
      button.cancelPress();
    }
    scrollTo(offset - delta);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragging = false;
    _velocity = _travel < dragThreshold
        ? 0
        : -(horizontal ? event.velocity.x : event.velocity.y);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _dragging = false;
    _velocity = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_dragging || !dt.isFinite || dt <= 0 || _velocity.abs() < 1) return;
    scrollTo(offset + _velocity * dt);
    _velocity *= math.exp(-friction * dt);
    if (offset == 0 || offset == maxOffset) _velocity = 0;
  }
}

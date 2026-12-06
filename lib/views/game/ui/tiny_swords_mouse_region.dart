import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:gunwave/views/game/ui/tiny_swords_sprites.dart';

/// Software cursor for mouse input; touch controls keep their normal behavior.
class TinySwordsMouseRegion extends StatefulWidget {
  const TinySwordsMouseRegion({required this.child, super.key});
  final Widget child;

  @override
  State<TinySwordsMouseRegion> createState() => _TinySwordsMouseRegionState();
}

class _TinySwordsMouseRegionState extends State<TinySwordsMouseRegion> {
  Offset? _position;
  // Cursor_01 is a 64px canvas; its arrow tip is at source pixel (22, 19).
  static const _size = 32.0;
  static const _hotspot = Offset(11, 9.5);

  void _move(PointerEvent event) {
    if (event.kind == PointerDeviceKind.mouse) {
      setState(() => _position = event.localPosition);
    }
  }

  @override
  Widget build(BuildContext context) {
    final position = _position;
    return MouseRegion(
      cursor: SystemMouseCursors.none,
      onEnter: _move,
      onHover: _move,
      onExit: (_) => setState(() => _position = null),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (position != null)
            Positioned(
              left: position.dx - _hotspot.dx,
              top: position.dy - _hotspot.dy,
              child: IgnorePointer(
                child: Image.asset(
                  TinySwordsSprites.cursor,
                  width: _size,
                  height: _size,
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

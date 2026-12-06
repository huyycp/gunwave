import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:gunwave/data/constants/game/game_ui.dart';

/// The Free Pack uses separated nine-slice cells, not complete panels.
/// Assemble the original PNGs once per cache; the cache owns the result.
abstract final class TinySwordsSprites {
  static const root = GameUiAssets.tinySwordsRoot;
  static const paper = GameUiAssets.paperPanelPath;
  static const wood = '${root}wood_table.png';
  static const banner = '${root}banner.png';
  static const cursor = '${root}cursor_01.png';
  static const selection = '${root}cursor_04.png';
  static const goldCoin = '${root}gold_coin.png';
  static const cell = 64.0;

  static Future<Sprite> panel(Images images, String path) async {
    final image = await images.fetchOrGenerate('assembled:$path', () async {
      final key = path.startsWith(images.prefix)
          ? path.substring(images.prefix.length)
          : path;
      final source = await images.load(key);
      // Paper/buttons: 64px cells at 0/128/256. Wood/banner: 128px
      // corners and a 64px center at 0/192/320, with 64px gutters.
      final corner = source.width == 448 ? cell * 2 : cell;
      final offsets = [0.0, corner + cell, corner + cell * 3];
      final lengths = [corner, cell, corner];
      final targetOffsets = [0.0, corner, corner + cell];
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final paint = Paint()..filterQuality = FilterQuality.none;
      for (var row = 0; row < 3; row++) {
        for (var column = 0; column < 3; column++) {
          canvas.drawImageRect(
            source,
            Rect.fromLTWH(
              offsets[column],
              offsets[row],
              lengths[column],
              lengths[row],
            ),
            Rect.fromLTWH(
              targetOffsets[column],
              targetOffsets[row],
              lengths[column],
              lengths[row],
            ),
            paint,
          );
        }
      }
      final picture = recorder.endRecording();
      try {
        final edge = (corner * 2 + cell).toInt();
        return await picture.toImage(edge, edge);
      } finally {
        picture.dispose();
      }
    });
    return Sprite(image)..paint.filterQuality = FilterQuality.none;
  }

  static Future<Sprite> button(
    Images images, {
    required bool red,
    required bool pressed,
  }) => panel(
    images,
    '${root}big_${red ? 'red' : 'blue'}_button_${pressed ? 'pressed' : 'regular'}.png',
  );
}

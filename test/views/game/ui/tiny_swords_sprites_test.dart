import 'dart:ui';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/ui/tiny_swords_sprites.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithFlameGame('separated UI tiles assemble without internal gaps', (
    game,
  ) async {
    for (final path in [
      TinySwordsSprites.paper,
      TinySwordsSprites.wood,
      TinySwordsSprites.banner,
      '${TinySwordsSprites.root}big_blue_button_regular.png',
      '${TinySwordsSprites.root}big_blue_button_pressed.png',
    ]) {
      final sprite = await TinySwordsSprites.panel(game.images, path);
      final cached = await TinySwordsSprites.panel(game.images, path);
      expect(identical(sprite.image, cached.image), isTrue);
      final edge =
          path == TinySwordsSprites.wood || path == TinySwordsSprites.banner
          ? 320
          : 192;
      expect(sprite.image.width, edge);
      expect(sprite.image.height, edge);
      final bytes = await sprite.image.toByteData(
        format: ImageByteFormat.rawRgba,
      );
      // Interior seams and center must contain panel art, never atlas gutters.
      final corner = edge == 320 ? 128 : 64;
      for (final point in [
        (corner, corner),
        (edge ~/ 2, edge ~/ 2),
        (corner - 1, edge ~/ 2),
        (edge ~/ 2, corner - 1),
      ]) {
        expect(
          bytes!.getUint8((point.$2 * edge + point.$1) * 4 + 3),
          greaterThan(0),
          reason: '$path at $point',
        );
      }
    }
  });
}

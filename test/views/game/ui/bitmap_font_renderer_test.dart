import 'dart:convert';
import 'dart:io';

import 'package:flame_test/flame_test.dart';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/ui/bitmap_font.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final localizedStrings = <String>[];
  setUpAll(() async {
    for (final language in ['en', 'vi']) {
      final values = jsonDecode(
        await File('lib/l10n/app_$language.arb').readAsString(),
      ) as Map<String, dynamic>;
      localizedStrings.addAll(values.values.whereType<String>());
    }
  });

  testWithFlameGame('bitmap font renders localized glyphs and falls back', (
    game,
  ) async {
    final renderer = await UiBitmapFont.load(game.images);
    for (final value in localizedStrings) {
      expect(
        renderer.sanitize(value),
        value,
        reason: 'Missing localized glyph in $value',
      );
    }
    const localizedLabel = 'Tiếng Việt: ải 1-5 • boss';

    expect(() => renderer.format(localizedLabel), returnsNormally);
    expect(renderer.sanitize(localizedLabel), localizedLabel);
    const lines = 'Tiếng Việt\nPhần thưởng';
    final multiline = renderer.format(lines);
    expect(renderer.sanitize(lines), lines);
    expect(
      multiline.metrics.height,
      greaterThan(renderer.format('Tiếng Việt').metrics.height),
    );
    expect(
      multiline.metrics.width,
      renderer.format('Phần thưởng').metrics.width,
    );
    expect(
      renderer.wrap('Tiếng Việt phần thưởng', 80).replaceAll('\n', ' '),
      'Tiếng Việt phần thưởng',
    );
    expect(renderer.sanitize('Map \u2603'), 'Map ?');
    expect(() => renderer.format('Map \u2603'), returnsNormally);

    final textBox = TextBoxComponent<UiBitmapFontRenderer>(
      text: 'Tiếng Việt: bảo vệ thế giới',
      textRenderer: renderer,
      boxConfig: const TextBoxConfig(maxWidth: 64, margins: EdgeInsets.zero),
      size: Vector2(64, 80),
    );
    await game.ensureAdd(textBox);
    expect(textBox.lines.length, greaterThan(1));
  });
}

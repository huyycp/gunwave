import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/cache.dart';
import 'package:flame/text.dart';
import 'package:flutter/services.dart';
import 'package:gunwave/data/constants/game/game_ui.dart';

/// Loads the bundled pixel font atlas and exposes Flame's sprite renderer.
abstract final class UiBitmapFont {
  static Future<UiBitmapFontRenderer> load(
    Images images, {
    AssetBundle? bundle,
    ui.Color? color,
    double scale = 1,
    double letterSpacing = 0,
  }) async {
    final fontImagePath = GameUiAssets.font.path;
    final imageKey = fontImagePath.startsWith(images.prefix)
        ? fontImagePath.substring(images.prefix.length)
        : fontImagePath;
    final image = await images.load(imageKey);
    final metadata = jsonDecode(
      await (bundle ?? rootBundle).loadString(GameUiAssets.fontMetadataPath),
    ) as Map<String, dynamic>;
    return fromMetadata(
      image,
      metadata,
      color: color,
      scale: scale,
      letterSpacing: letterSpacing,
    );
  }

  /// Creates a renderer from generated atlas metadata, also useful for tests.
  static UiBitmapFontRenderer fromMetadata(
    ui.Image image,
    Map<String, dynamic> metadata, {
    ui.Color? color,
    double scale = 1,
    double letterSpacing = 0,
  }) {
    final glyphRecords = metadata['glyphs'] as List<dynamic>;
    final glyphs = <Glyph>[];
    final supportedCharacters = <String>{};
    final width = (metadata['cellWidth'] as num).toDouble();
    final height = (metadata['cellHeight'] as num).toDouble();
    for (final record in glyphRecords) {
      final glyph = record as Map<String, dynamic>;
      final char = glyph['char'] as String;
      supportedCharacters.add(char);
      glyphs.add(
        Glyph(
          char,
          left: (glyph['x'] as num).toDouble(),
          top: (glyph['y'] as num).toDouble(),
          width: width,
          height: height,
        ),
      );
    }

    final fallback = metadata['fallback'] as String;
    if (!supportedCharacters.contains(fallback)) {
      throw const FormatException('The bitmap font fallback glyph is missing.');
    }

    final font = SpriteFont(
      source: image,
      size: (metadata['size'] as num).toDouble(),
      ascent: (metadata['ascent'] as num).toDouble(),
      glyphs: glyphs,
      defaultCharWidth: width,
    );
    return UiBitmapFontRenderer(
      font,
      supportedCharacters: supportedCharacters,
      fallback: fallback,
      color: color,
      scale: scale,
      letterSpacing: letterSpacing,
    );
  }
}

/// Substitutes unsupported Unicode characters with the visible fallback glyph.
class UiBitmapFontRenderer extends SpriteFontRenderer {
  UiBitmapFontRenderer(
    SpriteFont font, {
    required Set<String> supportedCharacters,
    required this.fallback,
    ui.Color? color,
    double scale = 1,
    double letterSpacing = 0,
    this.shadowColor,
  }) : _supportedCharacters = Set.unmodifiable(supportedCharacters),
       super.fromFont(
         font,
         color: color,
         scale: scale,
         letterSpacing: letterSpacing,
       );

  final Set<String> _supportedCharacters;
  final String fallback;
  final ui.Color? shadowColor;

  UiBitmapFontRenderer withColor(
    ui.Color color, {
    ui.Color? shadow,
    double? tracking,
  }) => UiBitmapFontRenderer(
    font,
    supportedCharacters: _supportedCharacters,
    fallback: fallback,
    color: color,
    scale: scale,
    letterSpacing: tracking ?? letterSpacing,
    shadowColor: shadow,
  );

  String sanitize(String text) => String.fromCharCodes(
    text.runes.map((rune) {
      final character = String.fromCharCode(rune);
      return character == '\n' || _supportedCharacters.contains(character)
          ? rune
          : fallback.runes.single;
    }),
  );

  /// Wraps localized text in renderer coordinates without losing any words.
  String wrap(String text, double maxWidth) {
    final lines = <String>[];
    for (final paragraph in text.split('\n')) {
      var line = '';
      for (final word in paragraph.split(' ')) {
        final candidate = line.isEmpty ? word : '$line $word';
        if (line.isNotEmpty &&
            super.format(sanitize(candidate)).metrics.width > maxWidth) {
          lines.add(line);
          line = word;
        } else {
          line = candidate;
        }
      }
      lines.add(line);
    }
    return sanitize(lines.join('\n'));
  }

  @override
  SpriteFontTextElement format(String text) {
    final clean = sanitize(text);
    final lines = clean.split('\n');
    final elements = [for (final line in lines) super.format(line)];
    final stride = font.size * scale * 1.3;
    final rects = <double>[];
    final transforms = <double>[];
    var width = 0.0;
    for (var index = 0; index < elements.length; index++) {
      final line = elements[index];
      rects.addAll(line.rects);
      final offsets = line.transforms.toList();
      for (var glyph = 3; glyph < offsets.length; glyph += 4) {
        offsets[glyph] += index * stride;
      }
      transforms.addAll(offsets);
      if (line.metrics.width > width) width = line.metrics.width;
    }
    final element = SpriteFontTextElement(
      source: font.source,
      transforms: Float32List.fromList(transforms),
      rects: Float32List.fromList(rects),
      paint: paint,
      metrics: LineMetrics(
        width: width,
        height: font.size * scale + (lines.length - 1) * stride,
        ascent: font.ascent * scale,
      ),
    );
    final shadow = shadowColor;
    return shadow == null ? element : _ShadowedGlyphs(element, shadow);
  }
}

/// A one-source-pixel shadow separates pale button lettering from blue art.
class _ShadowedGlyphs extends SpriteFontTextElement {
  _ShadowedGlyphs(SpriteFontTextElement element, ui.Color color)
    : shadowPaint = (ui.Paint()
        ..filterQuality = ui.FilterQuality.none
        ..colorFilter = ui.ColorFilter.mode(color, ui.BlendMode.srcIn)),
      super(
        source: element.source,
        transforms: element.transforms,
        rects: element.rects,
        paint: element.paint,
        metrics: element.metrics,
      );

  final ui.Paint shadowPaint;

  @override
  void draw(ui.Canvas canvas) {
    canvas.save();
    canvas.translate(1, 1);
    canvas.drawRawAtlas(
      source,
      transforms,
      rects,
      null,
      null,
      null,
      shadowPaint,
    );
    canvas.restore();
    super.draw(canvas);
  }
}

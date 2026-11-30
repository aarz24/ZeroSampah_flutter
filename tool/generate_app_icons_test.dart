// Renders the ZeroSampah launcher icons for every platform from the same
// painter as the in-app logo (BrandMarkPainter), so the two never drift.
//
// Regenerate after changing the mark:
//   flutter test tool/generate_app_icons_test.dart
//
// The XML that wires these images up (adaptive icons, splash themes, web
// manifest) is maintained by hand next to them.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zerosampah_flutter/core/widgets/ui_kit/brand.dart';

/// Android densities and their scale factors.
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

// Adaptive icon layers are 108 dp; launchers show the central 72 dp.
const _adaptiveGlyph = 72 / 108;

const _legacyTile = BrandMarkPainter(inset: 2 / 48, cornerRadius: .2);
const _legacyRound = BrandMarkPainter(
  frame: BrandMarkFrame.circle,
  inset: 2 / 48,
);
const _foreground = BrandMarkPainter(
  frame: BrandMarkFrame.none,
  glyphScale: _adaptiveGlyph,
);
const _background = BrandMarkPainter(
  frame: BrandMarkFrame.square,
  glyph: false,
);
const _monochrome = BrandMarkPainter(
  frame: BrandMarkFrame.none,
  glyphScale: _adaptiveGlyph,
  monochrome: Color(0xFFFFFFFF),
);
const _fullBleed = BrandMarkPainter(frame: BrandMarkFrame.square);
const _maskable = BrandMarkPainter(
  frame: BrandMarkFrame.square,
  glyphScale: .8,
);
const _round = BrandMarkPainter(frame: BrandMarkFrame.circle);
const _macTile = BrandMarkPainter(
  inset: 100 / 1024,
  cornerRadius: .225,
  shadow: true,
);
const _desktopTile = BrandMarkPainter(inset: 1 / 32, cornerRadius: .22);

Future<img.Image> _render(BrandMarkPainter painter, int size) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  painter.paint(canvas, Size.square(size.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  image.dispose();
  picture.dispose();
  return img.Image.fromBytes(
    width: size,
    height: size,
    bytes: bytes!.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
}

Future<void> _png(
  String path,
  BrandMarkPainter painter,
  int size, {
  bool opaque = false,
}) async {
  var image = await _render(painter, size);
  // App stores reject an alpha channel on full-bleed icons.
  if (opaque) image = image.convert(numChannels: 3);
  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(img.encodePng(image, level: 9));
  // ignore: avoid_print
  print('${size.toString().padLeft(4)} px  $path');
}

void main() {
  test('generate launcher icons', () async {
    const android = 'android/app/src/main/res';
    for (final MapEntry(key: density, value: scale) in _densities.entries) {
      int px(double dp) => (dp * scale).round();
      await _png(
        '$android/mipmap-$density/ic_launcher.png',
        _legacyTile,
        px(48),
      );
      await _png(
        '$android/mipmap-$density/ic_launcher_round.png',
        _legacyRound,
        px(48),
      );
      for (final (name, painter) in [
        ('ic_launcher_foreground', _foreground),
        ('ic_launcher_background', _background),
        ('ic_launcher_monochrome', _monochrome),
      ]) {
        await _png('$android/drawable-$density/$name.png', painter, px(108));
      }
      // Android 12+ splash: 240 dp, of which the central 160 dp circle shows.
      await _png(
        '$android/drawable-$density/splash_icon.png',
        _foreground,
        px(240),
      );
      // Earlier versions draw this on the launch window background.
      await _png('$android/drawable-$density/launch_logo.png', _round, px(112));
    }

    const ios = 'ios/Runner/Assets.xcassets';
    for (final (points, scales) in [
      (20.0, [1, 2, 3]),
      (29.0, [1, 2, 3]),
      (40.0, [1, 2, 3]),
      (60.0, [2, 3]),
      (76.0, [1, 2]),
      (83.5, [2]),
      (1024.0, [1]),
    ]) {
      for (final scale in scales) {
        final label = points == points.roundToDouble()
            ? points.toInt().toString()
            : points.toString();
        await _png(
          '$ios/AppIcon.appiconset/Icon-App-${label}x$label@${scale}x.png',
          _fullBleed,
          (points * scale).round(),
          opaque: true,
        );
      }
    }
    for (final (suffix, scale) in [('', 1), ('@2x', 2), ('@3x', 3)]) {
      await _png(
        '$ios/LaunchImage.imageset/LaunchImage$suffix.png',
        _round,
        112 * scale,
      );
    }

    for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
      await _png(
        'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$size.png',
        _macTile,
        size,
      );
    }

    final ico = [
      for (final size in [16, 24, 32, 48, 64, 128, 256])
        await _render(_desktopTile, size),
    ];
    File(
      'windows/runner/resources/app_icon.ico',
    ).writeAsBytesSync(img.IcoEncoder().encodeImages(ico));
    // ignore: avoid_print
    print('     ico  windows/runner/resources/app_icon.ico');

    await _png('web/favicon.png', _desktopTile, 32);
    await _png('web/icons/Icon-192.png', _fullBleed, 192, opaque: true);
    await _png('web/icons/Icon-512.png', _fullBleed, 512, opaque: true);
    await _png('web/icons/Icon-maskable-192.png', _maskable, 192, opaque: true);
    await _png('web/icons/Icon-maskable-512.png', _maskable, 512, opaque: true);

    // Brand sheet for documents and presentations.
    await _png(
      'docs/brand/zerosampah-mark-1024.png',
      _fullBleed,
      1024,
      opaque: true,
    );
    await _png(
      'docs/brand/zerosampah-mark-rounded-1024.png',
      const BrandMarkPainter(cornerRadius: .225),
      1024,
    );
    await _png(
      'docs/brand/zerosampah-glyph-1024.png',
      const BrandMarkPainter(frame: BrandMarkFrame.none),
      1024,
    );
    await _lockup('docs/brand/zerosampah-lockup.png');
  });
}

/// The mark beside the wordmark, in the proportions of BrandLogo.
Future<void> _lockup(String path) async {
  final serif = File('assets/fonts/DMSerifText-Regular.ttf').readAsBytesSync();
  await (FontLoader(
    'DM Serif Text',
  )..addFont(Future.value(ByteData.sublistView(serif)))).load();
  const mark = 480.0;
  final name = TextPainter(
    text: const TextSpan(
      text: 'ZeroSampah',
      style: TextStyle(
        fontFamily: 'DM Serif Text',
        fontSize: mark * .78,
        letterSpacing: -.3 / 28 * mark,
        height: 1.1,
        // The heading ink, AppSemanticColors.light.onSuccessContainer.
        color: Color(0xFF14532D),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = (mark * 1.3 + name.width).ceil();
  final height = mark.ceil();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const BrandMarkPainter().paint(canvas, const Size.square(mark));
  name.paint(canvas, Offset(mark * 1.3, (mark - name.height) / 2));
  name.dispose();
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  // ignore: avoid_print
  print('${'$width'.padLeft(4)} px  $path');
}

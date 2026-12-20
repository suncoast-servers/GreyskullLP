import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Regression guard for the v0.2.1 "completely black" Android icon.
///
/// An adaptive icon is drawn as two layers: a color background and a
/// foreground drawable. When every foreground pixel is transparent, Android
/// shows only the background (here #000000), so the launcher icon is a solid
/// black circle. That is what happened when empty placeholder PNGs were
/// committed under `drawable-*/ic_launcher_foreground.png` (#116 follow-up).
void main() {
  test('adaptive launcher foregrounds contain visible artwork', () {
    final foregrounds = Directory('android/app/src/main/res')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('/ic_launcher_foreground.png'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    expect(
      foregrounds,
      hasLength(greaterThanOrEqualTo(5)),
      reason: 'Expected one ic_launcher_foreground.png per Android density.',
    );

    for (final file in foregrounds) {
      final image = img.decodePng(file.readAsBytesSync());
      expect(image, isNotNull, reason: '${file.path} is not a valid PNG.');

      final hasVisiblePixel = image!.any((pixel) => pixel.a > 0);
      expect(
        hasVisiblePixel,
        isTrue,
        reason: '${file.path} is fully transparent, so the launcher renders a '
            'solid black icon. Re-export the Skeletor artwork (see '
            'pubspec.yaml flutter_launcher_icons).',
      );
    }
  });
}

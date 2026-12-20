import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/ contains no em dash characters', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        if (f.readAsStringSync().contains(String.fromCharCode(0x2014))) {
          offenders.add(f.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });
}

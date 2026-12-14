import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the architecture decision in docs/adr: business rules stay plain
/// Dart, so they run in any test and could move to a shared package or server.
void main() {
  test('lib/domain does not import Flutter or UI packages', () {
    final offenders = Directory('lib/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) {
          final source = f.readAsStringSync();
          return source.contains('package:flutter') || source.contains('package:material_ui');
        })
        .map((f) => f.path);

    expect(offenders, isEmpty);
  });
}

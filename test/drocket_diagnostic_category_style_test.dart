import 'package:d_rocket_devtools_extension/src/drocket_diagnostic_category_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('styles all Layer 10 and operations categories', () {
    for (final String category in <String>[
      'state',
      'identity',
      'security',
      'contracts',
      'operations',
    ]) {
      expect(diagnosticCategoryColor(category), isA<Color>());
      expect(diagnosticCategoryIcon(category), isA<IconData>());
    }
  });
}

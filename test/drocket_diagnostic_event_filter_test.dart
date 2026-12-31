import 'package:d_rocket_devtools_extension/src/drocket_diagnostic_event_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('filters by status, duration and request/response size', () {
    const DrocketDiagnosticEventFilter filter = DrocketDiagnosticEventFilter(
      status: 'error',
      duration: 'slow',
      size: 'large',
    );
    final Map<String, Object?> event = <String, Object?>{
      'success': false,
      'durationMicros': 250000,
      'metadata': <String, Object?>{
        'request': <String, Object?>{'bodyLength': 800000},
        'response': <String, Object?>{'bodyLength': 300000},
      },
    };

    expect(filter.matches(event), isTrue);
    expect(
      filter.matches(<String, Object?>{
        ...event,
        'success': true,
      }),
      isFalse,
    );
  });

  test('filters deterministic diagnostic classifications', () {
    const DrocketDiagnosticEventFilter filter = DrocketDiagnosticEventFilter(
      classification: 'stalled',
    );
    expect(
      filter.matches(<String, Object?>{'classification': 'stalled'}),
      isTrue,
    );
    expect(
      filter.matches(<String, Object?>{'classification': 'slow'}),
      isFalse,
    );
  });
}

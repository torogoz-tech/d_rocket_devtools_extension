import 'package:d_rocket_devtools_extension/src/drocket_diagnostic_details_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders structured REST request and response details',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DrocketDiagnosticDetailsDialog(
            event: <String, Object?>{
              'category': 'rest',
              'operation': 'POST',
              'startedAt': '2026-10-08T19:42:35.000Z',
              'finishedAt': '2026-10-08T19:42:35.008Z',
              'durationMicros': 8000,
              'success': true,
              'statusCode': 201,
              'metadata': <String, Object?>{
                'request': <String, Object?>{
                  'method': 'POST',
                  'url': 'https://api.example.test/eventos',
                  'body': '{"nombre":"demo"}',
                },
                'response': <String, Object?>{
                  'statusCode': 201,
                  'body': '{"id":"evt-1"}',
                },
              },
            },
          ),
        ),
      ),
    );

    expect(find.text('Diagnostic event'), findsOneWidget);
    expect(find.text('HTTP request'), findsOneWidget);
    expect(find.text('Request'), findsOneWidget);
    expect(find.text('Response'), findsOneWidget);
    expect(find.textContaining('"nombre": "demo"'), findsOneWidget);
    expect(find.textContaining('"id": "evt-1"'), findsOneWidget);
    expect(find.textContaining('08/10/2026'), findsNWidgets(2));
  });

  testWidgets('renders structured multipart request and response details',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DrocketDiagnosticDetailsDialog(
            event: <String, Object?>{
              'category': 'rest',
              'operation': 'POST',
              'startedAt': '2026-10-08T19:42:35.000Z',
              'durationMicros': 8000,
              'success': true,
              'metadata': <String, Object?>{
                'request': <String, Object?>{
                  'multipart': <String, Object?>{
                    'boundary': 'request-boundary',
                    'partCount': 2,
                    'parts': <Map<String, Object?>>[
                      <String, Object?>{
                        'name': 'file',
                        'filename': 'upload.bin',
                        'contentType': 'application/octet-stream',
                        'byteLength': 8,
                      },
                    ],
                  },
                },
                'response': <String, Object?>{
                  'retryAfter': '0',
                  'transfer': <String, Object?>{
                    'receivedBytes': 4,
                    'totalBytes': 4,
                  },
                  'multipart': <String, Object?>{
                    'boundary': 'response-boundary',
                    'partCount': 1,
                    'parts': <Map<String, Object?>>[
                      <String, Object?>{
                        'filename': 'result.bin',
                        'contentType': 'application/octet-stream',
                        'byteLength': 4,
                      },
                    ],
                  },
                },
              },
            },
          ),
        ),
      ),
    );

    expect(find.text('Multipart upload'), findsOneWidget);
    expect(find.text('Multipart response'), findsOneWidget);
    expect(find.text('upload.bin'), findsOneWidget);
    expect(find.text('result.bin'), findsOneWidget);
    expect(find.text('Parts'), findsNWidgets(2));
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Retry-After'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
  });

  testWidgets('renders database query plan details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DrocketDiagnosticDetailsDialog(
            event: <String, Object?>{
              'category': 'database',
              'operation': 'query',
              'startedAt': '2026-10-08T19:42:35.000Z',
              'success': true,
              'metadata': <String, Object?>{
                'sql': 'SELECT * FROM accounts WHERE id = ?',
                'table': 'accounts',
                'rowCount': 1,
                'queryPlan': <Object?>[
                  <String, Object?>{
                    'detail': 'SEARCH accounts USING INDEX account_id',
                  },
                ],
              },
            },
          ),
        ),
      ),
    );

    expect(find.text('Database query'), findsOneWidget);
    expect(find.text('Query plan'), findsOneWidget);
    expect(find.textContaining('SEARCH accounts'), findsNWidgets(2));
  });

  testWidgets('renders diagnostic classification details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DrocketDiagnosticDetailsDialog(
            event: <String, Object?>{
              'category': 'sync',
              'operation': 'sync.apply',
              'startedAt': '2026-01-01T00:00:00Z',
              'durationMicros': 3000000,
              'classification': 'stalled',
            },
          ),
        ),
      ),
    );

    expect(find.text('Classification'), findsOneWidget);
    expect(find.text('Stalled'), findsOneWidget);
  });
}

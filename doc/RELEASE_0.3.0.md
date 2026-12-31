# d_rocket_devtools_extension 0.3.0 companion notes

The DevTools extension remains independently versioned from the eight-package
d_rocket runtime line. This release provides the diagnostics timeline and
structured inspection UI used with d_rocket 3.0.0.

## Included

- Event-driven timeline for REST, SQLite/LINQ, migrations, sync, cache and
  realtime diagnostics.
- Timestamp ordering, category/status/duration filters and structured detail
  dialogs for request/response, multipart and query-plan data.
- Redaction-aware presentation of headers, cookies, credentials, SQL bind
  values and binary payloads.
- Import/export of NDJSON diagnostic sessions for reproducible support cases.
- A named public Dart library in addition to the Flutter DevTools entrypoint.

## Boundary

The extension is an optional development tool. It does not add a runtime
dependency to applications and does not replace the framework's diagnostics
event schema or security redaction policy.

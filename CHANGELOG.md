# Changelog

## [0.3.0] — 2026-12-09

* Updated the DevTools companion for d_rocket 3.0 diagnostics, state and
  transport event contracts. The companion package keeps its independent
  version line at 0.3.0.
* Added the named `d_rocket_devtools_extension` public library entrypoint so
  pub.dev consumers can import the extension package without a generic
  `main` library warning.

* Added live VM Service event subscription with automatic reconnect and
  duplicate suppression.
* Added timestamp sorting, category filters, search, p50/p95 latency,
  cache hit ratio, requests-per-minute and buffer status.
* Added structured REST, SQLite, migration, sync, cache and realtime modals.
* Added JSON formatting, copy-to-clipboard and NDJSON import/export support.
* Added structured multipart upload/response summaries showing boundaries,
  part counts, filenames, MIME types, byte sizes and content ranges.
* Added status, duration and request/response size filters to isolate slow,
  failed or unusually large events.
* Added `slow`, `stalled` and `reconnectLoop` classification badges, details
  and filtering for threshold-based diagnostics.
* Realtime events are displayed newest-first and expose reconnect/error counts
  through the diagnostics summary.

### Compatibility

* The extension is versioned independently from the d_rocket runtime and is
  intended to be released as the DevTools companion for the d_rocket 3.0
  package family.
* External DevTools/Chrome validation remains environment-dependent; the
  Flutter widget and buffer tests run locally.

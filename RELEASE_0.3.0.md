# d_rocket_devtools_extension 0.3.0

- Targets the d_rocket 3.0.0 diagnostics protocol.
- Supports live VM Service events, reconnect handling, category filters,
  timestamp ordering and structured detail dialogs.
- Adds status, duration and payload-size filters, plus realtime reconnect/error
  visibility in the summary metrics.
- REST multipart details show boundary, part count, filenames, content types,
  byte sizes and content ranges without displaying binary payloads.
- Keeps the extension version independent from the d_rocket runtime package.
- The checked-in `extension/devtools` build is regenerated with
  `build_and_copy` and verified by CI before validation; it is not edited
  manually.

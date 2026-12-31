/// Applies the user-facing filters used by the diagnostics event list.
class DrocketDiagnosticEventFilter {
  const DrocketDiagnosticEventFilter({
    this.category = 'all',
    this.status = 'all',
    this.duration = 'all',
    this.size = 'all',
    this.classification = 'all',
  });

  final String category;
  final String status;
  final String duration;
  final String size;
  final String classification;

  bool matches(Map<String, Object?> event) {
    if (category != 'all' && event['category'] != category) {
      return false;
    }
    if (status == 'success' && event['success'] == false) {
      return false;
    }
    if (status == 'error' && event['success'] != false) {
      return false;
    }
    if (classification != 'all' && event['classification'] != classification) {
      return false;
    }

    final double durationMs = _durationMs(event);
    if (duration == 'slow' && durationMs < 100) {
      return false;
    }
    if (duration == 'verySlow' && durationMs < 1000) {
      return false;
    }

    final int sizeBytes = _sizeBytes(event);
    if (size == 'large' && sizeBytes < 1024 * 1024) {
      return false;
    }
    if (size == 'veryLarge' && sizeBytes < 10 * 1024 * 1024) {
      return false;
    }
    return true;
  }

  static double _durationMs(Map<String, Object?> event) {
    final Object? raw = event['durationMicros'];
    return raw is num ? raw.toDouble() / 1000 : 0;
  }

  static int _sizeBytes(Map<String, Object?> event) {
    final Object? metadata = event['metadata'];
    if (metadata is! Map) return 0;
    final Object? request = metadata['request'];
    final Object? response = metadata['response'];
    return _payloadSize(request) + _payloadSize(response);
  }

  static int _payloadSize(Object? payload) {
    if (payload is! Map) return 0;
    final Object? bodyLength = payload['bodyLength'];
    return bodyLength is num ? bodyLength.toInt() : 0;
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'drocket_diagnostic_event_buffer.dart';
import 'drocket_diagnostic_event_tile.dart';
import 'drocket_diagnostic_metric_card.dart';
import 'drocket_diagnostics_screen.dart';
import 'drocket_diagnostic_event_filter.dart';

class DrocketDiagnosticsScreenState extends State<DrocketDiagnosticsScreen> {
  final DrocketDiagnosticEventBuffer eventBuffer =
      DrocketDiagnosticEventBuffer();
  final TextEditingController searchController = TextEditingController();
  String filter = 'all';
  String statusFilter = 'all';
  String durationFilter = 'all';
  String classificationFilter = 'all';
  String sizeFilter = 'all';
  String searchQuery = '';
  String? error;
  bool loading = true;
  bool connected = false;
  bool diagnosticsEnabled = false;
  bool includeSensitiveData = false;
  int bufferCapacity = 500;
  StreamSubscription<dynamic>? eventSubscription;

  List<Map<String, Object?>> get events => eventBuffer.items;

  @override
  void initState() {
    super.initState();
    serviceManager.connectedState.addListener(_handleConnectionStateChange);
    connected = serviceManager.connectedState.value.connected;
    loadSnapshot();
    listenToDiagnosticEvents();
  }

  void _handleConnectionStateChange() {
    final next = serviceManager.connectedState.value.connected;
    if (mounted) setState(() => connected = next);
    if (next) listenToDiagnosticEvents();
  }

  Future<void> listenToDiagnosticEvents() async {
    try {
      final service =
          serviceManager.service ?? await serviceManager.onServiceAvailable;
      if (!mounted) return;
      await eventSubscription?.cancel();
      eventSubscription = service.onExtensionEvent.listen((event) {
        if (event.extensionKind != 'd_rocket.diagnostic') return;
        final dynamic data = event.extensionData?.data;
        if (data is! Map) return;
        final diagnostic = data.cast<String, Object?>();
        if (!mounted) return;
        if (_hasEvent(diagnostic)) return;
        setState(() {
          eventBuffer.add(diagnostic);
        });
      });
    } catch (_) {
      // The refresh action remains available when VM Service is unavailable.
    }
  }

  bool _hasEvent(Map<String, Object?> candidate) =>
      eventBuffer.contains(candidate);

  Future<void> loadSnapshot() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await serviceManager.callServiceExtensionOnMainIsolate(
        'ext.d_rocket.diagnostics.snapshot',
      );
      final dynamic rawEvents = response.json?['events'];
      final dynamic rawBuffer = response.json?['buffer'];
      final dynamic rawCapacity =
          rawBuffer is Map ? rawBuffer['capacity'] : null;
      final dynamic rawEnabled = response.json?['enabled'];
      final dynamic rawSensitive = response.json?['includeSensitiveData'];
      if (rawCapacity is num) bufferCapacity = rawCapacity.toInt();
      if (rawEnabled is bool) diagnosticsEnabled = rawEnabled;
      if (rawSensitive is bool) includeSensitiveData = rawSensitive;
      if (rawEvents is List) {
        setState(() {
          eventBuffer.replaceAll(rawEvents.whereType<Map>().map(
                (event) => event.cast<String, Object?>(),
              ));
        });
      }
    } catch (value) {
      setState(() => error = value.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> clearEvents() async {
    await serviceManager.callServiceExtensionOnMainIsolate(
      'ext.d_rocket.diagnostics.clear',
    );
    setState(eventBuffer.clear);
  }

  Future<void> exportEvents() async {
    await Clipboard.setData(
      ClipboardData(
          text: const JsonEncoder.withIndent('  ').convert(visibleEvents)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Visible events copied to clipboard')),
    );
  }

  Future<void> importEventsFromClipboard() async {
    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clipboard?.text;
    if (text == null || text.trim().isEmpty) return;
    final imported = <Map<String, Object?>>[];
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      try {
        final value = jsonDecode(trimmed);
        if (value is Map) {
          imported.add(value.cast<String, Object?>());
        }
      } on FormatException {
        // Ignore non-event lines so a copied CLI log can be pasted safely.
      }
    }
    if (imported.isEmpty) return;
    setState(() {
      for (final event in imported) {
        eventBuffer.add(event);
      }
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${imported.length} event(s) imported')),
    );
  }

  @override
  void dispose() {
    eventSubscription?.cancel();
    serviceManager.connectedState.removeListener(_handleConnectionStateChange);
    searchController.dispose();
    super.dispose();
  }

  List<Map<String, Object?>> get visibleEvents => events.where((event) {
        final DrocketDiagnosticEventFilter eventFilter =
            DrocketDiagnosticEventFilter(
          category: filter,
          status: statusFilter,
          duration: durationFilter,
          size: sizeFilter,
          classification: classificationFilter,
        );
        if (!eventFilter.matches(event)) return false;
        if (searchQuery.trim().isEmpty) return true;
        final query = searchQuery.toLowerCase();
        return <String>[
          '${event['operation'] ?? ''}',
          '${event['category'] ?? ''}',
          '${event['startedAt'] ?? ''}',
          '${event['metadata'] ?? ''}',
        ].join(' ').toLowerCase().contains(query);
      }).toList(growable: false)
        ..sort((left, right) {
          final DateTime leftTime =
              DateTime.tryParse('${left['startedAt']}') ?? DateTime(1970);
          final DateTime rightTime =
              DateTime.tryParse('${right['startedAt']}') ?? DateTime(1970);
          return rightTime.compareTo(leftTime);
        });

  int get errorCount =>
      events.where((event) => event['success'] == false).length;

  double get averageDuration {
    final durations = _durations;
    if (durations.isEmpty) return 0;
    return durations.reduce((left, right) => left + right) / durations.length;
  }

  List<double> get _durations => events
      .map((event) => event['durationMicros'])
      .whereType<num>()
      .map((value) => value.toDouble() / 1000)
      .toList(growable: false);

  double _percentile(double percentile) {
    final durations = <double>[..._durations]..sort();
    if (durations.isEmpty) return 0;
    final index = ((durations.length - 1) * percentile).round();
    return durations[index];
  }

  double get p50Duration => _percentile(0.50);
  double get p95Duration => _percentile(0.95);

  String get cacheHitRatio {
    final cacheEvents = events.where((event) => event['category'] == 'cache');
    final total = cacheEvents.length;
    if (total == 0) return '—';
    final hits = cacheEvents
        .where((event) => (event['metadata'] as Map?)?['hit'] == true)
        .length;
    return '${(hits * 100 / total).toStringAsFixed(0)}%';
  }

  int get requestsPerMinute {
    final DateTime cutoff = DateTime.now().toUtc().subtract(
          const Duration(minutes: 1),
        );
    return events.where((event) {
      final started = DateTime.tryParse('${event['startedAt']}')?.toUtc();
      return started != null && started.isAfter(cutoff);
    }).length;
  }

  int get realtimeReconnects => events.where((event) {
        if (event['category'] != 'realtime') return false;
        final Object? metadata = event['metadata'];
        return metadata is Map && metadata['state'] == 'retrying';
      }).length;

  int get realtimeErrors => events.where((event) {
        if (event['category'] != 'realtime') return false;
        if (event['success'] == false) return true;
        final Object? metadata = event['metadata'];
        return metadata is Map && metadata['state'] == 'failed';
      }).length;

  Map<String, int> get eventCountsByCategory {
    final counts = <String, int>{};
    for (final event in events) {
      final category = '${event['category'] ?? 'unknown'}';
      counts[category] = (counts[category] ?? 0) + 1;
    }
    return counts;
  }

  List<int> get timelineBuckets {
    final now = DateTime.now().toUtc();
    final buckets = List<int>.filled(10, 0);
    for (final event in events) {
      final started = DateTime.tryParse('${event['startedAt']}')?.toUtc();
      if (started == null) continue;
      final secondsAgo = now.difference(started).inSeconds;
      if (secondsAgo < 0 || secondsAgo >= 600) continue;
      final index = 9 - (secondsAgo ~/ 60);
      buckets[index]++;
    }
    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('d_rocket diagnostics'),
        actions: <Widget>[
          Tooltip(
            message: connected ? 'Connected to VM Service' : 'Disconnected',
            child: Icon(
              Icons.circle,
              size: 11,
              color: connected ? Colors.greenAccent : Colors.redAccent,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 230,
            child: TextField(
              controller: searchController,
              decoration: const InputDecoration(
                hintText: 'Search events',
                prefixIcon: Icon(Icons.search, size: 18),
                isDense: true,
              ),
              onChanged: (value) => setState(() => searchQuery = value),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 150,
            child: DropdownButton<String>(
              isExpanded: true,
              value: filter,
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'all', child: Text('All events')),
                DropdownMenuItem(value: 'rest', child: Text('REST')),
                DropdownMenuItem(value: 'database', child: Text('Database')),
                DropdownMenuItem(value: 'linq', child: Text('LINQ')),
                DropdownMenuItem(value: 'migration', child: Text('Migration')),
                DropdownMenuItem(value: 'sync', child: Text('Sync')),
                DropdownMenuItem(value: 'cache', child: Text('Cache')),
                DropdownMenuItem(value: 'realtime', child: Text('Realtime')),
                DropdownMenuItem(value: 'state', child: Text('State')),
                DropdownMenuItem(value: 'identity', child: Text('Identity')),
                DropdownMenuItem(value: 'security', child: Text('Security')),
                DropdownMenuItem(value: 'contracts', child: Text('Contracts')),
                DropdownMenuItem(
                    value: 'operations', child: Text('Operations')),
              ],
              onChanged: (value) => setState(() => filter = value ?? 'all'),
            ),
          ),
          const SizedBox(width: 10),
          _buildFilterDropdown(
            value: statusFilter,
            width: 125,
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'all', child: Text('Any status')),
              DropdownMenuItem(value: 'success', child: Text('Success')),
              DropdownMenuItem(value: 'error', child: Text('Errors')),
            ],
            onChanged: (value) => setState(() => statusFilter = value ?? 'all'),
          ),
          const SizedBox(width: 10),
          _buildFilterDropdown(
            value: durationFilter,
            width: 135,
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'all', child: Text('Any duration')),
              DropdownMenuItem(value: 'slow', child: Text('> 100 ms')),
              DropdownMenuItem(value: 'verySlow', child: Text('> 1 s')),
            ],
            onChanged: (value) =>
                setState(() => durationFilter = value ?? 'all'),
          ),
          const SizedBox(width: 10),
          _buildFilterDropdown(
            value: sizeFilter,
            width: 120,
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'all', child: Text('Any size')),
              DropdownMenuItem(value: 'large', child: Text('> 1 MB')),
              DropdownMenuItem(value: 'veryLarge', child: Text('> 10 MB')),
            ],
            onChanged: (value) => setState(() => sizeFilter = value ?? 'all'),
          ),
          const SizedBox(width: 10),
          _buildFilterDropdown(
            value: classificationFilter,
            width: 150,
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'all', child: Text('Any classification')),
              DropdownMenuItem(value: 'slow', child: Text('Slow')),
              DropdownMenuItem(value: 'stalled', child: Text('Stalled')),
              DropdownMenuItem(
                value: 'reconnectLoop',
                child: Text('Reconnect loop'),
              ),
            ],
            onChanged: (value) => setState(
              () => classificationFilter = value ?? 'all',
            ),
          ),
          IconButton(
            tooltip: 'Refresh events',
            onPressed: loading ? null : loadSnapshot,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Clear events',
            onPressed: events.isEmpty ? null : clearEvents,
            icon: const Icon(Icons.delete_outline),
          ),
          IconButton(
            tooltip: 'Copy visible events',
            onPressed: visibleEvents.isEmpty ? null : exportEvents,
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: 'Import NDJSON from clipboard',
            onPressed: importEventsFromClipboard,
            icon: const Icon(Icons.file_upload_outlined),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 32),
        children: <Widget>[
          Text(
            'Runtime diagnostics',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Inspect activity across your data layer, synchronization, and realtime connections.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              DrocketDiagnosticMetricCard(
                label: 'Events',
                value: '${events.length}',
                icon: Icons.bolt,
              ),
              DrocketDiagnosticMetricCard(
                label: 'Average duration',
                value: '${averageDuration.toStringAsFixed(1)} ms',
                icon: Icons.speed,
              ),
              DrocketDiagnosticMetricCard(
                label: 'Errors',
                value: '$errorCount',
                icon: Icons.error_outline,
                accent: errorCount > 0 ? Colors.redAccent : Colors.green,
              ),
              DrocketDiagnosticMetricCard(
                label: 'P50 duration',
                value: '${p50Duration.toStringAsFixed(1)} ms',
                icon: Icons.speed,
              ),
              DrocketDiagnosticMetricCard(
                label: 'P95 duration',
                value: '${p95Duration.toStringAsFixed(1)} ms',
                icon: Icons.insights,
              ),
              DrocketDiagnosticMetricCard(
                label: 'Cache hit ratio',
                value: cacheHitRatio,
                icon: Icons.cached,
              ),
              DrocketDiagnosticMetricCard(
                label: 'Requests / minute',
                value: '$requestsPerMinute',
                icon: Icons.timeline,
              ),
              DrocketDiagnosticMetricCard(
                label: 'Realtime reconnects',
                value: '$realtimeReconnects',
                icon: Icons.sync,
              ),
              DrocketDiagnosticMetricCard(
                label: 'Realtime errors',
                value: '$realtimeErrors',
                icon: Icons.wifi_tethering_error,
                accent: realtimeErrors > 0 ? Colors.redAccent : Colors.green,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildBufferSummary(context),
          const SizedBox(height: 14),
          _buildTimelineChart(context),
          const SizedBox(height: 24),
          if (loading)
            const LinearProgressIndicator()
          else if (error != null)
            _buildError(context)
          else if (visibleEvents.isEmpty)
            _buildEmptyState(context)
          else
            ...visibleEvents.map(
              (event) => DrocketDiagnosticEventTile(event: event),
            ),
        ],
      ),
    );
  }

  Widget _buildBufferSummary(BuildContext context) {
    final counts = eventCountsByCategory.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join('   ');
    return Text(
      'Buffer ${events.length}/$bufferCapacity  •  '
      '${diagnosticsEnabled ? 'enabled' : 'disabled'}'
      '${includeSensitiveData ? '  •  sensitive payloads enabled' : ''}'
      '${counts.isEmpty ? '' : '  •  $counts'}',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }

  Widget _buildFilterDropdown({
    required String value,
    required double width,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return SizedBox(
      width: width,
      child: DropdownButton<String>(
        isExpanded: true,
        value: value,
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildTimelineChart(BuildContext context) {
    final buckets = timelineBuckets;
    final maximum =
        buckets.fold<int>(0, (max, value) => value > max ? value : max);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Events per minute (last 10 minutes)',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: 46,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  for (final value in buckets)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FractionallySizedBox(
                          heightFactor: maximum == 0 ? 0.04 : value / maximum,
                          alignment: Alignment.bottomCenter,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: <Widget>[
            Icon(Icons.monitor_heart_outlined, size: 42, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              'No diagnostic events yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text('Run an operation in your app and refresh this panel.'),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: const Icon(Icons.warning_amber_outlined),
        title: const Text('Could not load diagnostics'),
        subtitle: Text(error!),
        trailing: TextButton(
          onPressed: loadSnapshot,
          child: const Text('Retry'),
        ),
      ),
    );
  }
}

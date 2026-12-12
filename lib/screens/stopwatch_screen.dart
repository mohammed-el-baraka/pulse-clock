import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/notification_service.dart';
import '../utils/time_formatters.dart';

class _LapRecord {
  const _LapRecord({
    required this.number,
    required this.split,
    required this.total,
  });

  final int number;
  final Duration split;
  final Duration total;
}

class StopwatchScreen extends StatefulWidget {
  const StopwatchScreen({super.key});

  @override
  State<StopwatchScreen> createState() => _StopwatchScreenState();
}

class _StopwatchScreenState extends State<StopwatchScreen> {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  final List<_LapRecord> _laps = [];
  Duration _lastLapTotal = Duration.zero;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _toggleStartPause() {
    if (_stopwatch.isRunning) {
      _stopwatch.stop();
      _ticker?.cancel();
      NotificationService.instance.stopLiveService();
      setState(() {});
    } else {
      _stopwatch.start();
      final startTime = DateTime.now().subtract(_stopwatch.elapsed);
      NotificationService.instance.requestPermissions().then((_) {
        NotificationService.instance.startStopwatchForegroundService(startTime);
      });
      _ticker = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (mounted) setState(() {});
      });
      setState(() {});
    }
  }

  void _recordLap() {
    if (!_stopwatch.isRunning) return;
    final total = _stopwatch.elapsed;
    final split = total - _lastLapTotal;
    _lastLapTotal = total;
    setState(() {
      _laps.insert(
        0,
        _LapRecord(
          number: _laps.length + 1,
          split: split,
          total: total,
        ),
      );
    });
  }

  void _reset() {
    _ticker?.cancel();
    _stopwatch.stop();
    _stopwatch.reset();
    _lastLapTotal = Duration.zero;
    NotificationService.instance.stopLiveService();
    setState(() {
      _laps.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final elapsed = _stopwatch.elapsed;
    final secondProgress = (elapsed.inMilliseconds % 60000) / 60000.0;

    int? fastestNumber;
    int? slowestNumber;
    if (_laps.length >= 2) {
      var fastest = _laps.first;
      var slowest = _laps.first;
      for (final lap in _laps) {
        if (lap.split < fastest.split) fastest = lap;
        if (lap.split > slowest.split) slowest = lap;
      }
      fastestNumber = fastest.number;
      slowestNumber = slowest.number;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          SizedBox(
            width: 236,
            height: 236,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 236,
                  height: 236,
                  child: CircularProgressIndicator(
                    value: _stopwatch.isRunning || elapsed > Duration.zero
                        ? secondProgress
                        : 0,
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    backgroundColor:
                        scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                    color: scheme.primary,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatStopwatch(elapsed),
                      style: textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _stopwatch.isRunning
                          ? 'Tracking'
                          : elapsed > Duration.zero
                              ? 'Paused'
                              : 'Ready',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: _stopwatch.isRunning
                    ? _recordLap
                    : elapsed > Duration.zero
                        ? _reset
                        : null,
                icon: Icon(
                  _stopwatch.isRunning
                      ? Icons.flag_rounded
                      : Icons.refresh_rounded,
                ),
                label: Text(_stopwatch.isRunning ? 'Lap' : 'Reset'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              FilledButton.icon(
                onPressed: _toggleStartPause,
                icon: Icon(
                  _stopwatch.isRunning
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(_stopwatch.isRunning ? 'Pause' : 'Start'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _laps.isEmpty
                ? Center(
                    child: Text(
                      'Tap Lap while running to record splits',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _laps.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final lap = _laps[index];
                      final isFastest = lap.number == fastestNumber;
                      final isSlowest = lap.number == slowestNumber;

                      return Card(
                        elevation: 0,
                        color: scheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: scheme.primaryContainer,
                                child: Text(
                                  '${lap.number}',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '+${formatStopwatch(lap.split)}',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'Total ${formatStopwatch(lap.total)}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              if (isFastest)
                                Chip(
                                  label: const Text('Fastest'),
                                  side: BorderSide.none,
                                  backgroundColor: scheme.primaryContainer,
                                  labelStyle: TextStyle(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              else if (isSlowest)
                                Chip(
                                  label: const Text('Slowest'),
                                  side: BorderSide.none,
                                  backgroundColor: scheme.errorContainer,
                                  labelStyle: TextStyle(
                                    color: scheme.onErrorContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

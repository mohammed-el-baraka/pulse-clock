import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../utils/time_formatters.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    this.storage,
    this.startButtonKey,
    this.onStartTapped,
  });

  final StorageService? storage;
  final GlobalKey? startButtonKey;
  final VoidCallback? onStartTapped;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> with WidgetsBindingObserver {
  static const List<Duration> _presets = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 25),
    Duration(minutes: 45),
  ];

  late final StorageService _storage = widget.storage ?? StorageService();

  Duration _totalDuration = const Duration(minutes: 5);
  Duration _remaining = const Duration(minutes: 5);
  DateTime? _endTime;
  Timer? _countdownTimer;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  bool _isRunning = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreTimerState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning && _endTime != null) {
      _syncWithEndTime();
    }
  }

  Future<void> _restoreTimerState() async {
    final snapshot = await _storage.loadTimerState();
    if (!mounted || snapshot == null) return;
    final total = Duration(seconds: snapshot.totalSeconds);
    final endMillis = snapshot.endTimeMillis;
    if (endMillis != null) {
      final end = DateTime.fromMillisecondsSinceEpoch(endMillis);
      final left = end.difference(DateTime.now());
      if (left > Duration.zero) {
        setState(() {
          _totalDuration = total;
          _endTime = end;
          _remaining = left;
          _isRunning = true;
          _isFinished = false;
        });
        _startTicker();
      } else {
        setState(() {
          _totalDuration = total;
          _remaining = Duration.zero;
          _endTime = null;
          _isRunning = false;
          _isFinished = true;
        });
        await _storage.saveTimerState(totalSeconds: total.inSeconds);
      }
    } else {
      setState(() {
        _totalDuration = total;
        _remaining = total;
      });
    }
  }

  void _startTicker() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      _syncWithEndTime();
    });
  }

  void _syncWithEndTime() {
    final end = _endTime;
    if (end == null) return;
    final left = end.difference(DateTime.now());
    if (left <= Duration.zero) {
      _countdownTimer?.cancel();
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      _storage.saveTimerState(totalSeconds: _totalDuration.inSeconds);
      setState(() {
        _remaining = Duration.zero;
        _endTime = null;
        _isRunning = false;
        _isFinished = true;
      });
    } else {
      setState(() {
        _remaining = left;
      });
    }
  }

  Future<void> _startOrPause() async {
    if (_isRunning) {
      _countdownTimer?.cancel();
      final left = _endTime?.difference(DateTime.now()) ?? _remaining;
      await NotificationService.instance.cancelTimerNotification();
      await _storage.saveTimerState(totalSeconds: _totalDuration.inSeconds);
      if (!mounted) return;
      setState(() {
        _remaining = left > Duration.zero ? left : Duration.zero;
        _endTime = null;
        _isRunning = false;
      });
      return;
    }

    var startRemaining = _remaining;
    if (startRemaining <= Duration.zero) {
      startRemaining = _totalDuration;
    }

    await NotificationService.instance.requestPermissions();
    final settings = await _storage.loadSettings();
    final end = DateTime.now().add(startRemaining);
    await NotificationService.instance.startTimerForegroundService(
      endTime: end,
      totalDuration: _totalDuration,
      settings: settings,
    );
    await _storage.saveTimerState(
      totalSeconds: _totalDuration.inSeconds,
      endTimeMillis: end.millisecondsSinceEpoch,
    );

    if (!mounted) return;
    setState(() {
      _remaining = startRemaining;
      _endTime = end;
      _isRunning = true;
      _isFinished = false;
    });
    _startTicker();
    widget.onStartTapped?.call();
  }

  Future<void> _reset() async {
    _countdownTimer?.cancel();
    await NotificationService.instance.cancelTimerNotification();
    await NotificationService.instance.dismissAlarm();
    await _storage.saveTimerState(totalSeconds: _totalDuration.inSeconds);
    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _isFinished = false;
      _endTime = null;
      _remaining = _totalDuration;
    });
  }

  Future<void> _selectPreset(Duration preset) async {
    _countdownTimer?.cancel();
    await NotificationService.instance.cancelTimerNotification();
    await _storage.saveTimerState(totalSeconds: preset.inSeconds);
    if (!mounted) return;
    setState(() {
      _totalDuration = preset;
      _remaining = preset;
      _endTime = null;
      _isRunning = false;
      _isFinished = false;
    });
  }

  Future<void> _addOneMinute() async {
    final nextTotal = _totalDuration + const Duration(minutes: 1);
    final nextRemaining = _remaining + const Duration(minutes: 1);
    DateTime? nextEnd = _endTime?.add(const Duration(minutes: 1));

    if (_isRunning && nextEnd != null) {
      final settings = await _storage.loadSettings();
      await NotificationService.instance.startTimerForegroundService(
        endTime: nextEnd,
        totalDuration: nextTotal,
        settings: settings,
      );
      await _storage.saveTimerState(
        totalSeconds: nextTotal.inSeconds,
        endTimeMillis: nextEnd.millisecondsSinceEpoch,
      );
    } else {
      await _storage.saveTimerState(totalSeconds: nextTotal.inSeconds);
    }

    if (!mounted) return;
    setState(() {
      _totalDuration = nextTotal;
      _remaining = nextRemaining;
      _endTime = nextEnd;
      _isFinished = false;
    });
  }

  Future<void> _openCustomDurationSheet() async {
    var hours = _totalDuration.inHours.clamp(0, 23);
    var minutes = (_totalDuration.inMinutes % 60).clamp(0, 59);
    var seconds = (_totalDuration.inSeconds % 60).clamp(0, 59);

    final picked = await showModalBottomSheet<Duration>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final scheme = Theme.of(context).colorScheme;
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Custom Timer',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _TimeUnitStepper(
                        label: 'Hours',
                        value: hours,
                        onDecrement: () => setModalState(
                          () => hours = (hours - 1).clamp(0, 23),
                        ),
                        onIncrement: () => setModalState(
                          () => hours = (hours + 1).clamp(0, 23),
                        ),
                      ),
                      _TimeUnitStepper(
                        label: 'Minutes',
                        value: minutes,
                        onDecrement: () => setModalState(
                          () => minutes = (minutes - 1).clamp(0, 59),
                        ),
                        onIncrement: () => setModalState(
                          () => minutes = (minutes + 1).clamp(0, 59),
                        ),
                      ),
                      _TimeUnitStepper(
                        label: 'Seconds',
                        value: seconds,
                        onDecrement: () => setModalState(
                          () => seconds = (seconds - 5).clamp(0, 55),
                        ),
                        onIncrement: () => setModalState(
                          () => seconds = (seconds + 5).clamp(0, 55),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        final duration = Duration(
                          hours: hours,
                          minutes: minutes,
                          seconds: seconds,
                        );
                        Navigator.of(context).pop(
                          duration > Duration.zero
                              ? duration
                              : const Duration(minutes: 1),
                        );
                      },
                      child: const Text('Set Timer'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (picked != null) {
      await _selectPreset(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final progress = _totalDuration.inMilliseconds > 0
        ? (_remaining.inMilliseconds / _totalDuration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        children: [
          Card(
            elevation: 0,
            color: scheme.primaryContainer.withValues(alpha: 0.45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.schedule_rounded,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatClockTime(_now),
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          formatFriendlyDate(_now),
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isRunning)
                    Chip(
                      label: const Text('Alert Armed'),
                      avatar: Icon(
                        Icons.notifications_active_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                      side: BorderSide.none,
                      backgroundColor: scheme.surface,
                    )
                  else
                    IconButton.filledTonal(
                      tooltip: 'Test notification',
                      onPressed: () async {
                        await NotificationService.instance.requestPermissions();
                        await NotificationService.instance
                            .showTimerFinishedNow();
                      },
                      icon: const Icon(Icons.notifications_active_outlined),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (_isFinished)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                elevation: 0,
                color: scheme.tertiaryContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ListTile(
                  leading: Icon(
                    Icons.notifications_active_rounded,
                    color: scheme.onTertiaryContainer,
                  ),
                  title: Text(
                    'Time is up!',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                ),
              ),
            ),
          SizedBox(
            width: 248,
            height: 248,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 248,
                  height: 248,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    backgroundColor:
                        scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                    color: _isFinished ? scheme.tertiary : scheme.primary,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatCountdown(_remaining),
                      style: textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'of ${formatCountdown(_totalDuration)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('+1:00'),
                      onPressed: _addOneMinute,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final preset in _presets)
                ChoiceChip(
                  label: Text('${preset.inMinutes}m'),
                  selected: _totalDuration == preset,
                  onSelected: (_) => _selectPreset(preset),
                ),
              ActionChip(
                avatar: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Custom'),
                onPressed: _openCustomDurationSheet,
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: _reset,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              FilledButton.icon(
                key: widget.startButtonKey,
                onPressed: _startOrPause,
                icon: Icon(
                  _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(_isRunning ? 'Pause' : 'Start'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeUnitStepper extends StatelessWidget {
  const _TimeUnitStepper({
    required this.label,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final int value;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 8),
        IconButton.filledTonal(
          onPressed: onIncrement,
          icon: const Icon(Icons.keyboard_arrow_up_rounded),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            value.toString().padLeft(2, '0'),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ),
        IconButton.filledTonal(
          onPressed: onDecrement,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
      ],
    );
  }
}

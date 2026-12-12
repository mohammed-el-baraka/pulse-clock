import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/app_settings.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _timerAlarmId = 1001;

  static const String _timerChannelId = 'pulse_clock_alarm_channel_v2';
  static const String _timerChannelName = 'Timer Alarms';
  static const String _timerChannelDesc =
      'High-priority alerts when your countdown timer finishes';

  static const MethodChannel _liveChannel = MethodChannel(
    'pulse_clock/live_notification',
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(settings: initSettings);
      if (!kIsWeb && Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _timerChannelId,
            _timerChannelName,
            description: _timerChannelDesc,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
      }
      _initialized = true;
    } catch (_) {
      // Ignore in widget tests or unsupported host environments.
    }
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    await init();
    if (!kIsWeb && Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      try {
        await androidImpl?.requestNotificationsPermission();
        await androidImpl?.requestExactAlarmsPermission();
      } catch (_) {}
    }
  }

  Future<void> startTimerForegroundService({
    required DateTime endTime,
    required Duration totalDuration,
    required AppSettings settings,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _liveChannel.invokeMethod('startTimerService', {
        'endMillis': endTime.millisecondsSinceEpoch,
        'totalMillis': totalDuration.inMilliseconds,
        'alarmSound': settings.alarmSoundEnabled,
        'vibration': settings.vibrationEnabled,
        'vibrationPattern': settings.vibrationPattern.name,
      });
    } catch (e) {
      debugPrint('PulseClock: startTimerService failed: $e');
    }
  }

  Future<void> startStopwatchForegroundService(DateTime startTime) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _liveChannel.invokeMethod('startStopwatchService', {
        'startMillis': startTime.millisecondsSinceEpoch,
      });
    } catch (e) {
      debugPrint('PulseClock: startStopwatchService failed: $e');
    }
  }

  Future<void> stopLiveService() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _liveChannel.invokeMethod('stopLiveService');
    } catch (_) {}
  }

  Future<void> dismissAlarm() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _liveChannel.invokeMethod('dismissAlarm');
    } catch (_) {}
  }

  NotificationDetails _timerDetails() {
    const androidDetails = AndroidNotificationDetails(
      _timerChannelId,
      _timerChannelName,
      channelDescription: _timerChannelDesc,
      importance: Importance.max,
      priority: Priority.max,
      enableVibration: true,
      playSound: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      fullScreenIntent: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );
    return const NotificationDetails(android: androidDetails);
  }

  Future<void> scheduleTimerNotification(Duration delay) async {
    if (kIsWeb || delay <= Duration.zero) return;
    await init();
    if (!_initialized) return;

    final scheduled = tz.TZDateTime.now(tz.local).add(delay);
    final details = _timerDetails();

    for (final mode in const [
      AndroidScheduleMode.alarmClock,
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ]) {
      try {
        await _plugin.zonedSchedule(
          id: _timerAlarmId,
          title: 'Time is up!',
          body: 'Your Pulse Clock timer has finished.',
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: mode,
        );
        return;
      } catch (_) {}
    }
  }

  Future<void> showTimerFinishedNow() async {
    if (kIsWeb) return;
    await init();
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: _timerAlarmId,
        title: 'Time is up!',
        body: 'Your Pulse Clock timer has finished.',
        notificationDetails: _timerDetails(),
      );
    } catch (_) {}
  }

  Future<void> cancelTimerNotification() async {
    if (kIsWeb) return;
    await stopLiveService();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _timerAlarmId);
    } catch (_) {}
  }
}

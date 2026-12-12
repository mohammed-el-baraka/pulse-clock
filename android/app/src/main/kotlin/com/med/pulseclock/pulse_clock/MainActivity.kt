package com.med.pulseclock.pulse_clock

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME = "pulse_clock/live_notification"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startTimerService" -> {
                        val endMillis = call.argument<Number>("endMillis")?.toLong()
                            ?: System.currentTimeMillis()
                        val totalMillis = call.argument<Number>("totalMillis")?.toLong()
                            ?: 60_000L
                        val alarmSound = call.argument<Boolean>("alarmSound") ?: true
                        val vibration = call.argument<Boolean>("vibration") ?: true
                        val pattern = call.argument<String>("vibrationPattern") ?: "strong"

                        val intent = Intent(this, LiveTimerService::class.java).apply {
                            action = LiveTimerService.ACTION_START_TIMER
                            putExtra(LiveTimerService.EXTRA_END_MILLIS, endMillis)
                            putExtra(LiveTimerService.EXTRA_TOTAL_MILLIS, totalMillis)
                            putExtra(LiveTimerService.EXTRA_ALARM_SOUND, alarmSound)
                            putExtra(LiveTimerService.EXTRA_VIBRATION, vibration)
                            putExtra(LiveTimerService.EXTRA_VIBRATION_PATTERN, pattern)
                        }
                        startCompatForegroundService(intent)
                        result.success(null)
                    }

                    "startStopwatchService" -> {
                        val startMillis = call.argument<Number>("startMillis")?.toLong()
                            ?: System.currentTimeMillis()
                        val intent = Intent(this, LiveTimerService::class.java).apply {
                            action = LiveTimerService.ACTION_START_STOPWATCH
                            putExtra(LiveTimerService.EXTRA_START_MILLIS, startMillis)
                        }
                        startCompatForegroundService(intent)
                        result.success(null)
                    }

                    "stopLiveService" -> {
                        val intent = Intent(this, LiveTimerService::class.java).apply {
                            action = LiveTimerService.ACTION_STOP_LIVE
                        }
                        startService(intent)
                        result.success(null)
                    }

                    "dismissAlarm" -> {
                        val intent = Intent(this, LiveTimerService::class.java).apply {
                            action = LiveTimerService.ACTION_DISMISS_ALARM
                        }
                        startService(intent)
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun startCompatForegroundService(intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }
}

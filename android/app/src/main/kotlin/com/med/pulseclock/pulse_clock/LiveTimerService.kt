package com.med.pulseclock.pulse_clock

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import java.util.Locale

class LiveTimerService : Service() {
    companion object {
        const val ACTION_START_TIMER = "com.med.pulseclock.START_TIMER"
        const val ACTION_START_STOPWATCH = "com.med.pulseclock.START_STOPWATCH"
        const val ACTION_STOP_LIVE = "com.med.pulseclock.STOP_LIVE"
        const val ACTION_DISMISS_ALARM = "com.med.pulseclock.DISMISS_ALARM"

        const val EXTRA_END_MILLIS = "endMillis"
        const val EXTRA_TOTAL_MILLIS = "totalMillis"
        const val EXTRA_START_MILLIS = "startMillis"
        const val EXTRA_ALARM_SOUND = "alarmSound"
        const val EXTRA_VIBRATION = "vibration"
        const val EXTRA_VIBRATION_PATTERN = "vibrationPattern"

        private const val LIVE_CHANNEL_ID = "pulse_clock_fgs_live_v1"
        private const val ALARM_CHANNEL_ID = "pulse_clock_fgs_alarm_v1"
        private const val LIVE_NOTIFICATION_ID = 2001
        private const val ALARM_NOTIFICATION_ID = 2002
    }

    private val handler = Handler(Looper.getMainLooper())
    private var mode: String? = null
    private var endMillis: Long = 0L
    private var totalMillis: Long = 0L
    private var startMillis: Long = 0L
    private var alarmSound: Boolean = true
    private var vibrationEnabled: Boolean = true
    private var vibrationPattern: String = "strong"

    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null

    private val ticker = object : Runnable {
        override fun run() {
            when (mode) {
                ACTION_START_TIMER -> {
                    val left = endMillis - System.currentTimeMillis()
                    if (left <= 0L) {
                        triggerAlarm()
                        return
                    }
                    updateTimerNotification(left)
                    handler.postDelayed(this, 1000L)
                }

                ACTION_START_STOPWATCH -> {
                    val elapsed = (System.currentTimeMillis() - startMillis).coerceAtLeast(0L)
                    updateStopwatchNotification(elapsed)
                    handler.postDelayed(this, 1000L)
                }
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannels()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START_TIMER -> {
                stopAlarmMedia()
                handler.removeCallbacks(ticker)
                mode = ACTION_START_TIMER
                endMillis = intent.getLongExtra(EXTRA_END_MILLIS, System.currentTimeMillis())
                totalMillis = intent.getLongExtra(EXTRA_TOTAL_MILLIS, 60_000L).coerceAtLeast(1000L)
                alarmSound = intent.getBooleanExtra(EXTRA_ALARM_SOUND, true)
                vibrationEnabled = intent.getBooleanExtra(EXTRA_VIBRATION, true)
                vibrationPattern = intent.getStringExtra(EXTRA_VIBRATION_PATTERN) ?: "strong"

                val left = (endMillis - System.currentTimeMillis()).coerceAtLeast(0L)
                startAsForeground(buildTimerNotification(left))
                handler.postDelayed(ticker, 1000L)
            }

            ACTION_START_STOPWATCH -> {
                stopAlarmMedia()
                handler.removeCallbacks(ticker)
                mode = ACTION_START_STOPWATCH
                startMillis = intent.getLongExtra(EXTRA_START_MILLIS, System.currentTimeMillis())
                val elapsed = (System.currentTimeMillis() - startMillis).coerceAtLeast(0L)
                startAsForeground(buildStopwatchNotification(elapsed))
                handler.postDelayed(ticker, 1000L)
            }

            ACTION_STOP_LIVE -> {
                handler.removeCallbacks(ticker)
                mode = null
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }

            ACTION_DISMISS_ALARM -> {
                stopAlarmMedia()
                val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(ALARM_NOTIFICATION_ID)
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(ticker)
        stopAlarmMedia()
        super.onDestroy()
    }

    private fun startAsForeground(notification: Notification) {
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(
                LIVE_NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(LIVE_NOTIFICATION_ID, notification)
        }
    }

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val live = NotificationChannel(
                LIVE_CHANNEL_ID,
                "Live Timer & Stopwatch",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows live countdown and stopwatch progress"
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
            }
            val alarm = NotificationChannel(
                ALARM_CHANNEL_ID,
                "Timer Alarm",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Rings when your countdown timer finishes"
                setSound(null, null)
                enableVibration(false)
            }
            nm.createNotificationChannel(live)
            nm.createNotificationChannel(alarm)
        }
    }

    private fun launchPendingIntent(): PendingIntent {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            this,
            10,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun actionPendingIntent(action: String, reqCode: Int): PendingIntent {
        val intent = Intent(this, LiveTimerService::class.java).apply {
            this.action = action
        }
        return PendingIntent.getService(
            this,
            reqCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun buildTimerNotification(leftMillis: Long): Notification {
        val formatted = formatDuration(leftMillis)
        val totalSecs = (totalMillis / 1000L).toInt().coerceAtLeast(1)
        val elapsedSecs = ((totalMillis - leftMillis) / 1000L).toInt().coerceIn(0, totalSecs)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, LIVE_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val stopAction = Notification.Action.Builder(
            null,
            "Stop",
            actionPendingIntent(ACTION_STOP_LIVE, 21)
        ).build()

        builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Timer • $formatted")
            .setContentText("Counting down • Tap to open")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setProgress(totalSecs, elapsedSecs, false)
            .setColor(0xFFA78BFA.toInt())
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(launchPendingIntent())
            .addAction(stopAction)

        if (Build.VERSION.SDK_INT >= 36) {
            builder.setRequestPromotedOngoing(true)
            builder.setShortCriticalText(formatted)
        }

        return builder.build()
    }

    private fun buildStopwatchNotification(elapsedMillis: Long): Notification {
        val formatted = formatDuration(elapsedMillis)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, LIVE_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val stopAction = Notification.Action.Builder(
            null,
            "Stop",
            actionPendingIntent(ACTION_STOP_LIVE, 22)
        ).build()

        builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Stopwatch • $formatted")
            .setContentText("Running • Tap to open")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setColor(0xFFA78BFA.toInt())
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(launchPendingIntent())
            .addAction(stopAction)

        if (Build.VERSION.SDK_INT >= 36) {
            builder.setRequestPromotedOngoing(true)
            builder.setShortCriticalText(formatted)
        }

        return builder.build()
    }

    private fun updateTimerNotification(leftMillis: Long) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(LIVE_NOTIFICATION_ID, buildTimerNotification(leftMillis))
    }

    private fun updateStopwatchNotification(elapsedMillis: Long) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(LIVE_NOTIFICATION_ID, buildStopwatchNotification(elapsedMillis))
    }

    private fun triggerAlarm() {
        mode = null
        stopForeground(STOP_FOREGROUND_REMOVE)

        if (alarmSound) {
            try {
                val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                mediaPlayer = MediaPlayer().apply {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    setDataSource(applicationContext, alarmUri)
                    isLooping = true
                    prepare()
                    start()
                }
            } catch (_: Exception) {}
        }

        if (vibrationEnabled) {
            try {
                val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                    vm.defaultVibrator
                } else {
                    @Suppress("DEPRECATION")
                    getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                }
                vibrator = vib
                val timings = when (vibrationPattern) {
                    "gentle" -> longArrayOf(0, 250, 500)
                    "continuous" -> longArrayOf(0, 800, 200)
                    else -> longArrayOf(0, 500, 300, 500, 600)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vib.vibrate(VibrationEffect.createWaveform(timings, 0))
                } else {
                    @Suppress("DEPRECATION")
                    vib.vibrate(timings, 0)
                }
            } catch (_: Exception) {}
        }

        val dismissAction = Notification.Action.Builder(
            null,
            "Dismiss Alarm",
            actionPendingIntent(ACTION_DISMISS_ALARM, 23)
        ).build()

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, ALARM_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val alarmNotif = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Time is up!")
            .setContentText("Tap Dismiss to stop the alarm")
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setColor(0xFFA78BFA.toInt())
            .setContentIntent(launchPendingIntent())
            .addAction(dismissAction)
            .build()

        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(ALARM_NOTIFICATION_ID, alarmNotif)

        // Auto-stop alarm sound/vibration after 45 seconds so it doesn't ring forever.
        handler.postDelayed({
            stopAlarmMedia()
        }, 45_000L)
    }

    private fun stopAlarmMedia() {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null
        try {
            vibrator?.cancel()
        } catch (_: Exception) {}
        vibrator = null
    }

    private fun formatDuration(millis: Long): String {
        val totalSeconds = (millis / 1000L).coerceAtLeast(0L)
        val hours = totalSeconds / 3600L
        val minutes = (totalSeconds % 3600L) / 60L
        val seconds = totalSeconds % 60L
        return if (hours > 0L) {
            String.format(Locale.US, "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            String.format(Locale.US, "%02d:%02d", minutes, seconds)
        }
    }
}

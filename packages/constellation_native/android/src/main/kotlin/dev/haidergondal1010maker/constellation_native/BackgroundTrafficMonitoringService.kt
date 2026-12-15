
package dev.haidergondal1010maker.constellation_native

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.TrafficStats
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import java.util.Locale
import android.graphics.Color
import org.json.JSONArray
import org.json.JSONObject

class BackgroundTrafficMonitoringService : Service() {

    companion object {
        const val ACTION_START =
            "dev.haidergondal1010maker.constellation.START_TRAFFIC_MONITORING"
        const val ACTION_STOP =
            "dev.haidergondal1010maker.constellation.STOP_TRAFFIC_MONITORING"

        const val PREFS_NAME = "constellation_background_traffic"
        const val KEY_ENABLED = "enabled"
        const val KEY_DOWNLOADED = "downloaded_bytes"
        const val KEY_UPLOADED = "uploaded_bytes"
        const val KEY_DOWNLOAD_RATE = "download_mbps"
        const val KEY_UPLOAD_RATE = "upload_mbps"
        const val KEY_STARTED_AT = "started_at"

        const val KEY_SAMPLES = "traffic_samples"
        private const val MAX_SAMPLES = 300

        const val ACTION_NOTIFICATION_QUICK_ACTION =
    "dev.haidergondal1010maker.constellation.NOTIFICATION_QUICK_ACTION"

const val EXTRA_NOTIFICATION_ACTION = "constellation_notification_action"

const val QUICK_ACTION_SCAN_DEVICES = "scan_devices"
const val QUICK_ACTION_SPEED_TEST = "speed_test"

private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
private const val KEY_QUICK_ACTIONS_ENABLED =
    "flutter.automation_persistent_notification"

        private const val CHANNEL_ID = "background_traffic_monitoring"
        private const val NOTIFICATION_ID = 4101
    }

    private val handler = Handler(Looper.getMainLooper())
    private val preferences by lazy {
        getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
    }

    private var previousRx = -1L
    private var previousTx = -1L
    private var lastNotificationUpdate = 0L
    private var previousSampleTime = 0L

    private val sampler = object : Runnable {
        override fun run() {
            sampleTraffic()
            handler.postDelayed(this, 1000)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        if (!preferences.getBoolean(KEY_ENABLED, false)) {
            preferences.edit()
                .putBoolean(KEY_ENABLED, true)
                .putLong(KEY_DOWNLOADED, 0L)
                .putLong(KEY_UPLOADED, 0L)
                .putFloat(KEY_DOWNLOAD_RATE, 0f)
                .putFloat(KEY_UPLOAD_RATE, 0f)
                .putLong(KEY_STARTED_AT, System.currentTimeMillis())
                .apply()
        }

        startAsForeground()
        previousRx = TrafficStats.getTotalRxBytes()
        previousTx = TrafficStats.getTotalTxBytes()
        previousSampleTime = System.currentTimeMillis()

        handler.removeCallbacks(sampler)
        handler.post(sampler)

        return START_STICKY
    }

    private fun startAsForeground() {
        val notification = buildNotification("Collecting phone traffic")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun sampleTraffic() {
    val currentRx = TrafficStats.getTotalRxBytes()
    val currentTx = TrafficStats.getTotalTxBytes()
    val now = System.currentTimeMillis()

    if (currentRx < 0 || currentTx < 0) return

    if (previousRx >= 0 && previousTx >= 0) {
        val received = (currentRx - previousRx).coerceAtLeast(0)
        val transmitted = (currentTx - previousTx).coerceAtLeast(0)

        val elapsedSeconds =
            (now - previousSampleTime).coerceAtLeast(1) / 1000.0

        val downloadMbps = received * 8.0 / elapsedSeconds / 1_000_000
        val uploadMbps = transmitted * 8.0 / elapsedSeconds / 1_000_000

        val downloaded = preferences.getLong(KEY_DOWNLOADED, 0L)
        val uploaded = preferences.getLong(KEY_UPLOADED, 0L)

        preferences.edit()
    .putLong(KEY_DOWNLOADED, downloaded + received)
    .putLong(KEY_UPLOADED, uploaded + transmitted)
    .putFloat(KEY_DOWNLOAD_RATE, downloadMbps.toFloat())
    .putFloat(KEY_UPLOAD_RATE, uploadMbps.toFloat())
    .apply()

saveSample(
    downloadMbps = downloadMbps,
    uploadMbps = uploadMbps,
    timestamp = now
)
    }

    previousRx = currentRx
    previousTx = currentTx
    previousSampleTime = now

    if (now - lastNotificationUpdate >= 5000) {
        lastNotificationUpdate = now
        val download = preferences.getFloat(KEY_DOWNLOAD_RATE, 0f)
        val upload = preferences.getFloat(KEY_UPLOAD_RATE, 0f)

        getSystemService(NotificationManager::class.java).notify(
            NOTIFICATION_ID,
            buildNotification(
                " ${formatRate(download)}    ${formatRate(upload)}"
            )
        )
    }
}

    private fun formatRate(value: Float): String {
        return String.format(Locale.US, "%.2f Mbps", value)
    }

private fun saveSample(
    downloadMbps: Double,
    uploadMbps: Double,
    timestamp: Long
) {
    val samples = try {
        JSONArray(preferences.getString(KEY_SAMPLES, "[]"))
    } catch (_: Exception) {
        JSONArray()
    }

    samples.put(
        JSONObject().apply {
            put("timestamp", timestamp)
            put("downloadMbps", downloadMbps)
            put("uploadMbps", uploadMbps)
        }
    )

    val trimmed = JSONArray()
    val startIndex = (samples.length() - MAX_SAMPLES).coerceAtLeast(0)

    for (i in startIndex until samples.length()) {
        trimmed.put(samples.getJSONObject(i))
    }

    preferences.edit()
        .putString(KEY_SAMPLES, trimmed.toString())
        .apply()
}

fun getTrafficSnapshot(): Map<String, Any> {
    val samples = try {
        JSONArray(preferences.getString(KEY_SAMPLES, "[]"))
    } catch (_: Exception) {
        JSONArray()
    }

    return mapOf(
        "isRunning" to preferences.getBoolean(KEY_ENABLED, false),
        "downloadedBytes" to preferences.getLong(KEY_DOWNLOADED, 0L),
        "uploadedBytes" to preferences.getLong(KEY_UPLOADED, 0L),
        "downloadMbps" to preferences.getFloat(KEY_DOWNLOAD_RATE, 0f).toDouble(),
        "uploadMbps" to preferences.getFloat(KEY_UPLOAD_RATE, 0f).toDouble(),
        "startedAt" to preferences.getLong(KEY_STARTED_AT, 0L),
        "samples" to (0 until samples.length()).map { index ->
            val sample = samples.getJSONObject(index)
            mapOf(
                "timestamp" to sample.getLong("timestamp"),
                "downloadMbps" to sample.getDouble("downloadMbps"),
                "uploadMbps" to sample.getDouble("uploadMbps")
            )
        }
    )
}

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Background traffic monitoring",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows when Constellation is monitoring phone traffic."
            }

            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }
    }

    private fun buildNotification(content: String): Notification {
    val launchIntent = packageManager.getLaunchIntentForPackage(packageName)

    val contentPendingIntent = launchIntent?.let {
        PendingIntent.getActivity(
            this,
            0,
            it,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    val stopIntent = Intent(this, BackgroundTrafficMonitoringService::class.java)
        .setAction(ACTION_STOP)

    val stopPendingIntent = PendingIntent.getService(
        this,
        1,
        stopIntent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        Notification.Builder(this, CHANNEL_ID)
    } else {
        Notification.Builder(this)
    }

    val download = preferences.getFloat(KEY_DOWNLOAD_RATE, 0f)
    val upload = preferences.getFloat(KEY_UPLOAD_RATE, 0f)

    val style = Notification.InboxStyle()
        .setBigContentTitle("Constellation traffic monitoring")
        .addLine("DOWNLOAD     ${formatRate(download)}")
        .addLine("UPLOAD           ${formatRate(upload)}")
        .setSummaryText("Live phone network activity")

    builder
        .setSmallIcon(android.R.drawable.stat_notify_sync)
        .setContentTitle("Constellation traffic monitoring")
        .setContentText(content)
        .setStyle(style)
        .setColor(Color.rgb(25, 135, 84))
        .setColorized(true)
        .setCategory(Notification.CATEGORY_SERVICE)
        .setOngoing(true)
        .setOnlyAlertOnce(true)
        .setContentIntent(contentPendingIntent)
        .addAction(
            android.R.drawable.ic_media_pause,
            "Stop",
            stopPendingIntent
        )

    val quickActionsEnabled = getSharedPreferences(
        FLUTTER_PREFS_NAME,
        MODE_PRIVATE
    ).getBoolean(KEY_QUICK_ACTIONS_ENABLED, true)

    if (quickActionsEnabled) {
        fun createQuickActionPendingIntent(action: String, requestCode: Int): PendingIntent {
            val intent = Intent().setClassName(
    this,
    "$packageName.MainActivity"
).apply {
    this.action = ACTION_NOTIFICATION_QUICK_ACTION
    putExtra(EXTRA_NOTIFICATION_ACTION, action)
    flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or
        Intent.FLAG_ACTIVITY_SINGLE_TOP
}

            return PendingIntent.getActivity(
                this,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        builder.addAction(
            android.R.drawable.ic_menu_search,
            "Scan Devices",
            createQuickActionPendingIntent(QUICK_ACTION_SCAN_DEVICES, 2)
        )

        builder.addAction(
            android.R.drawable.ic_menu_compass,
            "Speed Test",
            createQuickActionPendingIntent(QUICK_ACTION_SPEED_TEST, 3)
        )
    }

    return builder.build()
}

    override fun onDestroy() {
        handler.removeCallbacks(sampler)
        preferences.edit()
            .putBoolean(KEY_ENABLED, false)
            .putFloat(KEY_DOWNLOAD_RATE, 0f)
            .putFloat(KEY_UPLOAD_RATE, 0f)
            .apply()

        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}

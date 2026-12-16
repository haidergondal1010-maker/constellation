
package dev.haidergondal1010maker.constellation_native

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.net.TrafficStats
import android.util.Log
import kotlin.concurrent.thread
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

class ConstellationNativePlugin : FlutterPlugin {

    private lateinit var channel: MethodChannel
    private lateinit var applicationContext: Context
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        channel = MethodChannel(
            binding.binaryMessenger,
            "constellation/traffic_stats"
        )

        channel.setMethodCallHandler { call, result ->
            when (call.method) {

                "showQuickActionsNotification" -> {
    QuickActionsNotificationManager.show(applicationContext)
    result.success(true)
}

"hideQuickActionsNotification" -> {
    QuickActionsNotificationManager.hide(applicationContext)
    result.success(true)
}
                "getBackgroundTrafficSnapshot" -> {
    val preferences = applicationContext.getSharedPreferences(
        BackgroundTrafficMonitoringService.PREFS_NAME,
        Context.MODE_PRIVATE
    )

    val samplesJson = try {
        org.json.JSONArray(
            preferences.getString(
                BackgroundTrafficMonitoringService.KEY_SAMPLES,
                "[]"
            )
        )
    } catch (_: Exception) {
        org.json.JSONArray()
    }

    result.success(
        mapOf(
            "isRunning" to preferences.getBoolean(
                BackgroundTrafficMonitoringService.KEY_ENABLED,
                false
            ),
            "downloadedBytes" to preferences.getLong(
                BackgroundTrafficMonitoringService.KEY_DOWNLOADED,
                0L
            ),
            "uploadedBytes" to preferences.getLong(
                BackgroundTrafficMonitoringService.KEY_UPLOADED,
                0L
            ),
            "downloadMbps" to preferences.getFloat(
                BackgroundTrafficMonitoringService.KEY_DOWNLOAD_RATE,
                0f
            ).toDouble(),
            "uploadMbps" to preferences.getFloat(
                BackgroundTrafficMonitoringService.KEY_UPLOAD_RATE,
                0f
            ).toDouble(),
            "startedAt" to preferences.getLong(
                BackgroundTrafficMonitoringService.KEY_STARTED_AT,
                0L
            ),
            "samples" to (0 until samplesJson.length()).map { index ->
                val sample = samplesJson.getJSONObject(index)
                mapOf(
                    "timestamp" to sample.getLong("timestamp"),
                    "downloadMbps" to sample.getDouble("downloadMbps"),
                    "uploadMbps" to sample.getDouble("uploadMbps")
                )
            }
        )
    )
}
                "getTotalBytes" -> {
                    result.success(
                        mapOf(
                            "rxBytes" to TrafficStats.getTotalRxBytes(),
                            "txBytes" to TrafficStats.getTotalTxBytes()
                        )
                    )
                }
                "startBackgroundTrafficMonitoring" -> {
    val intent = Intent(
        applicationContext,
        BackgroundTrafficMonitoringService::class.java
    ).setAction(BackgroundTrafficMonitoringService.ACTION_START)

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        applicationContext.startForegroundService(intent)
    } else {
        applicationContext.startService(intent)
    }

    result.success(true)
}

"stopBackgroundTrafficMonitoring" -> {
    val intent = Intent(
        applicationContext,
        BackgroundTrafficMonitoringService::class.java
    )

    applicationContext.stopService(intent)

    applicationContext.getSharedPreferences(
        BackgroundTrafficMonitoringService.PREFS_NAME,
        Context.MODE_PRIVATE
    ).edit()
        .putBoolean(BackgroundTrafficMonitoringService.KEY_ENABLED, false)
        .apply()

    result.success(true)
}

"isBackgroundTrafficMonitoringRunning" -> {
    val enabled = applicationContext.getSharedPreferences(
        BackgroundTrafficMonitoringService.PREFS_NAME,
        Context.MODE_PRIVATE
    ).getBoolean(
        BackgroundTrafficMonitoringService.KEY_ENABLED,
        false
    )

    result.success(enabled)
}

                "getNeighborMacs" -> {
    thread {
        val macs = getNeighborMacs()
        Handler(Looper.getMainLooper()).post { result.success(macs) }
    }
}

                else -> result.notImplemented()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    private fun getNeighborMacs(): Map<String, String> {
        val devices = mutableMapOf<String, String>()

        try {
            val process = Runtime.getRuntime().exec(
                arrayOf("ip", "neigh", "show")
            )

            val output = process.inputStream
                .bufferedReader()
                .use { it.readText() }

            val errorOutput = process.errorStream
                .bufferedReader()
                .use { it.readText() }

            val exitCode = process.waitFor()

            if (exitCode != 0) {
                Log.e("ConstellationARP", "ip neigh failed: $errorOutput")
                return devices
            }

            val macRegex = Regex(
                "^(?:[0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$"
            )

            output.lines().forEach { line ->
                val columns = line.trim().split(Regex("\\s+"))

                if (columns.size < 5) return@forEach

                val ipAddress = columns[0]
                val macIndex = columns.indexOf("lladdr")

                if (macIndex == -1) return@forEach

                val macAddress = columns.getOrNull(macIndex + 1)
                    ?: return@forEach

                val state = columns.last()

                val validState = state == "REACHABLE" ||
                    state == "STALE" ||
                    state == "DELAY" ||
                    state == "PROBE"

                val isIPv4 = ipAddress.count { it == '.' } == 3

                if (
                    isIPv4 &&
                    validState &&
                    macRegex.matches(macAddress) &&
                    macAddress != "00:00:00:00:00:00"
                ) {
                    devices[ipAddress] = macAddress.uppercase()
                }
            }
        } catch (e: Exception) {
            Log.e("ConstellationARP", "MAC discovery failed", e)
        }

        return devices
    }
}

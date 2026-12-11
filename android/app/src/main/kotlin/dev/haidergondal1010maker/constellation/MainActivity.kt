
package dev.haidergondal1010maker.constellation

import android.net.TrafficStats
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "constellation/traffic_stats"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "getTotalBytes" -> {
                    val receivedBytes = TrafficStats.getTotalRxBytes()
                    val transmittedBytes = TrafficStats.getTotalTxBytes()

                    result.success(
                        mapOf(
                            "rxBytes" to receivedBytes,
                            "txBytes" to transmittedBytes
                        )
                    )
                }

                "getNeighborMacs" -> {
                    result.success(getNeighborMacs())
                }

                else -> result.notImplemented()
            }
        }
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

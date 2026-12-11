
package dev.haidergondal1010maker.constellation

import android.net.TrafficStats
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

                else -> result.notImplemented()
            }
        }
    }
}

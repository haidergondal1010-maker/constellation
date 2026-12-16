package dev.haidergondal1010maker.constellation

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "constellation/notification_actions"
        private const val EXTRA_NOTIFICATION_ACTION =
            "constellation_notification_action"
    }

    private var notificationChannel: MethodChannel? = null
override fun popSystemNavigator(): Boolean {
    moveTaskToBack(true)
    return true
}
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        notificationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )

        notificationChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingNotificationAction" -> {
                    val action = intent?.getStringExtra(
                        EXTRA_NOTIFICATION_ACTION
                    )

                    intent?.removeExtra(EXTRA_NOTIFICATION_ACTION)

                    result.success(action)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        val action = intent.getStringExtra(EXTRA_NOTIFICATION_ACTION)

        if (action != null) {
            notificationChannel?.invokeMethod(
                "notificationAction",
                action
            )
        }
    }
}
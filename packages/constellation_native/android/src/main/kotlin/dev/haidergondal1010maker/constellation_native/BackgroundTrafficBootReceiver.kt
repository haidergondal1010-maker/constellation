
package dev.haidergondal1010maker.constellation_native

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.app.NotificationManager
import android.os.Build

class BackgroundTrafficBootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        if (
            intent?.action != Intent.ACTION_BOOT_COMPLETED &&
            intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }

        val notificationsEnabled = context
            .getSystemService(NotificationManager::class.java)
            .areNotificationsEnabled()

        if (notificationsEnabled &&
            QuickActionsNotificationManager.isEnabled(context)
        ) {
            QuickActionsNotificationManager.show(context)
        }

        val preferences = context.getSharedPreferences(
            BackgroundTrafficMonitoringService.PREFS_NAME,
            Context.MODE_PRIVATE
        )

        if (!preferences.getBoolean(
                BackgroundTrafficMonitoringService.KEY_ENABLED,
                false
            )
        ) {
            return
        }

        if (!notificationsEnabled) return

        val serviceIntent = Intent(
            context,
            BackgroundTrafficMonitoringService::class.java
        ).setAction(BackgroundTrafficMonitoringService.ACTION_START)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (_: IllegalStateException) {
            // Android may prevent background service startup in restricted states.
        }
    }
}

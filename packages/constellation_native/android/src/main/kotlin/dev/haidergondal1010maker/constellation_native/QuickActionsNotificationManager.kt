
package dev.haidergondal1010maker.constellation_native

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build

object QuickActionsNotificationManager {

    const val NOTIFICATION_ID = 4102
    private const val CHANNEL_ID = "constellation_quick_actions"
    private const val CHANNEL_NAME = "Constellation quick actions"

    private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
    private const val KEY_ENABLED =
        "flutter.automation_persistent_notification"

    private const val ACTION_NOTIFICATION_QUICK_ACTION =
        "dev.haidergondal1010maker.constellation.NOTIFICATION_QUICK_ACTION"

    private const val EXTRA_NOTIFICATION_ACTION =
        "constellation_notification_action"

    fun isEnabled(context: Context): Boolean {
        return context.getSharedPreferences(
            FLUTTER_PREFS_NAME,
            Context.MODE_PRIVATE
        ).getBoolean(KEY_ENABLED, true)
    }

    fun show(context: Context) {
        if (!isEnabled(context)) return

        val manager = context.getSystemService(
            NotificationManager::class.java
        )

        if (!manager.areNotificationsEnabled()) return

        createChannel(context)

        fun actionIntent(action: String, requestCode: Int): PendingIntent {
            val intent = Intent().setClassName(
                context,
                "${context.packageName}.MainActivity"
            ).apply {
                this.action = ACTION_NOTIFICATION_QUICK_ACTION
                putExtra(EXTRA_NOTIFICATION_ACTION, action)
                flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }

            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )
        }

        val launchIntent =
            context.packageManager.getLaunchIntentForPackage(context.packageName)

        val contentPendingIntent = launchIntent?.let {
            PendingIntent.getActivity(
                context,
                4102,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_LOW)
        }

        val notification = builder
            .setSmallIcon(android.R.drawable.ic_menu_manage)
            .setContentTitle("Constellation")
            .setContentText("Quick network actions")
            .setColor(Color.rgb(25, 135, 84))
            .setCategory(Notification.CATEGORY_STATUS)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setContentIntent(contentPendingIntent)
            .addAction(
                android.R.drawable.ic_menu_search,
                "Scan Devices",
                actionIntent("scan_devices", 4103)
            )
            .addAction(
                android.R.drawable.ic_menu_compass,
                "Speed Test",
                actionIntent("speed_test", 4104)
            )
            .build()

        try {
            manager.notify(NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
            // Notification permission may have been revoked.
        }
    }

    fun hide(context: Context) {
        context.getSystemService(NotificationManager::class.java)
            .cancel(NOTIFICATION_ID)
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Persistent shortcuts for common network actions."
            setShowBadge(false)
        }

        context.getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }
}

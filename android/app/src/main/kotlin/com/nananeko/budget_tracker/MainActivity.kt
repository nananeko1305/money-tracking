package com.nananeko.budget_tracker

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createUpdatesChannel()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The Dart side of this is lib/services/bank_notices.dart.
        val channel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "budget_tracker/bank_notices")
        BankNotices.onAdded = { runOnUiThread { channel.invokeMethod("changed", null) } }
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isEnabled" -> result.success(listenerEnabled())
                    "openSettings" -> {
                        openListenerSettings()
                        result.success(null)
                    }
                    "pending" -> result.success(BankNotices.pending(this))
                    "markDone" -> {
                        BankNotices.markDone(this, call.arguments<List<String>>() ?: emptyList())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        BankNotices.onAdded = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private val listener: ComponentName
        get() = ComponentName(this, BankNotificationListener::class.java)

    private fun listenerEnabled(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            return getSystemService(NotificationManager::class.java)
                .isNotificationListenerAccessGranted(listener)
        }
        val enabled = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        return enabled.split(":").any { ComponentName.unflattenFromString(it) == listener }
    }

    // Straight to this app's own switch where the phone can; otherwise the
    // list of every app with notification access.
    private fun openListenerSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val detail = Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                .putExtra(
                    Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                    listener.flattenToString(),
                )
            try {
                startActivity(detail)
                return
            } catch (e: ActivityNotFoundException) {
                // Falls through to the list.
            }
        }
        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
    }

    // Channel used by release push notifications (see the FCM meta-data in
    // AndroidManifest.xml). Creating an existing channel is a no-op.
    private fun createUpdatesChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "updates",
            getString(R.string.notification_channel_updates),
            NotificationManager.IMPORTANCE_HIGH,
        )
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }
}

package com.nananeko.budget_tracker

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Keeps the notifications of the user's banking app (see [BankNotices]) so
 * the app can offer them as expenses. It runs only after the user turns on
 * notification access for the app in the phone's settings, and every other
 * app's notifications are let go unread.
 */
class BankNotificationListener : NotificationListenerService() {
    override fun onListenerConnected() {
        // What arrived while the listener was not connected.
        val active = try {
            activeNotifications
        } catch (e: RuntimeException) {
            null
        }
        active?.forEach(::keep)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn?.let(::keep)
    }

    private fun keep(sbn: StatusBarNotification) {
        if (!BankNotices.isSource(this, sbn.packageName)) return
        val notification = sbn.notification
        if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString().orEmpty()
        if (title.isBlank() && text.isBlank()) return
        BankNotices.add(
            this,
            id = "${sbn.key}|${sbn.postTime}",
            source = sbn.packageName,
            title = title,
            text = text,
            postedAt = sbn.postTime,
        )
    }
}

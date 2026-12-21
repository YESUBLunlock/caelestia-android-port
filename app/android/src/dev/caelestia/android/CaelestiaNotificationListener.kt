package dev.caelestia.android

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.CopyOnWriteArrayList

class CaelestiaNotificationListener : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        connected = true
        refreshActive()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        connected = false
        entries.clear()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        refreshActive()
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        refreshActive()
    }

    private fun refreshActive() {
        val current = try {
            activeNotifications ?: emptyArray()
        } catch (_: Throwable) {
            return
        }
        val pm = applicationContext.packageManager
        val next = ArrayList<JSONObject>()
        current
            .filter { !it.isOngoing }
            .sortedByDescending { it.postTime }
            .take(30)
            .forEach { sbn ->
                val extras = sbn.notification?.extras
                val title = extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
                val body = extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
                if (title.isEmpty() && body.isEmpty()) return@forEach
                val appName = try {
                    val ai = pm.getApplicationInfo(sbn.packageName, 0)
                    pm.getApplicationLabel(ai).toString()
                } catch (_: Throwable) {
                    sbn.packageName
                }
                next.add(
                    JSONObject()
                        .put("key", sbn.key)
                        .put("packageName", sbn.packageName)
                        .put("appName", appName)
                        .put("title", title)
                        .put("body", body)
                        .put("timestamp", sbn.postTime)
                )
            }
        entries.clear()
        entries.addAll(next)
    }

    companion object {
        @Volatile
        private var connected: Boolean = false
        private val entries = CopyOnWriteArrayList<JSONObject>()

        @JvmStatic
        fun isConnected(): Boolean = connected

        @JvmStatic
        fun getNotificationsJson(): String {
            val arr = JSONArray()
            entries.forEach { arr.put(it) }
            return arr.toString()
        }
    }
}

package dev.caelestia.android

import android.app.Activity
import android.app.ActivityManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Environment
import android.os.StatFs
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream

object CaelestiaBridge {

    @Volatile
    private var currentMode: String = "app"

    private const val HOME_ALIAS_CLASS = "dev.caelestia.android.HomeAlias"

    @JvmStatic
    fun recordDesktopMode(mode: String) {
        currentMode = mode
    }

    @JvmStatic
    fun getDesktopMode(context: Context): String = currentMode

    @JvmStatic
    fun isHomeAliasEnabled(context: Context): Boolean {
        val cn = ComponentName(context, HOME_ALIAS_CLASS)
        val state = context.packageManager.getComponentEnabledSetting(cn)
        return state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED
    }

    @JvmStatic
    fun setHomeAliasEnabled(context: Context, enabled: Boolean): Boolean {
        return try {
            val cn = ComponentName(context, HOME_ALIAS_CLASS)
            val newState = if (enabled) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            context.packageManager.setComponentEnabledSetting(
                cn,
                newState,
                PackageManager.DONT_KILL_APP
            )
            true
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun isDefaultHome(context: Context): Boolean {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = context.packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
        return resolved?.activityInfo?.packageName == context.packageName
    }

    @JvmStatic
    fun openDefaultHomeSettings(context: Context): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_HOME_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun switchToFallbackLauncher(context: Context): Boolean {
        return try {
            val pm = context.packageManager
            val query = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val candidates = pm.queryIntentActivities(query, 0)
            val oem = candidates.firstOrNull { it.activityInfo.packageName != context.packageName }
                ?: return false
            val launch = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                setClassName(oem.activityInfo.packageName, oem.activityInfo.name)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(launch)
            true
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun listInstalledAppsJson(context: Context): String {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolved = pm.queryIntentActivities(intent, 0)
        val arr = JSONArray()
        val seen = HashSet<String>()

        resolved
            .sortedBy { it.loadLabel(pm).toString().lowercase() }
            .forEach { info ->
                val pkg = info.activityInfo.packageName
                if (pkg == context.packageName || !seen.add(pkg)) return@forEach
                val obj = JSONObject()
                    .put("label", info.loadLabel(pm).toString())
                    .put("packageName", pkg)
                arr.put(obj)
            }
        return arr.toString()
    }

    @JvmStatic
    fun launchApp(context: Context, packageName: String): Boolean {
        return try {
            val launchIntent = context.packageManager.getLaunchIntentForPackage(packageName)
                ?: return false
            launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(launchIntent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun getAppIconPng(context: Context, packageName: String, sizePx: Int): ByteArray? {
        return try {
            val drawable: Drawable = context.packageManager.getApplicationIcon(packageName)
            val size = sizePx.coerceIn(32, 256)
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(canvas)
            ByteArrayOutputStream().use { out ->
                bmp.compress(Bitmap.CompressFormat.PNG, 90, out)
                bmp.recycle()
                out.toByteArray()
            }
        } catch (_: Throwable) {
            null
        }
    }

    @JvmStatic
    fun getBatteryPercent(context: Context): Int {
        val bm = context.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
        val direct = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
        if (direct in 0..100) return direct
        val sticky = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = sticky?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = sticky?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        return if (level >= 0 && scale > 0) (level * 100 / scale) else 100
    }

    @JvmStatic
    fun isBatteryCharging(context: Context): Boolean {
        val sticky = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val status = sticky?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        return status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
    }

    @JvmStatic
    fun setWindowBrightness(context: Context, value: Float) {
        val activity = context as? Activity ?: return
        activity.runOnUiThread {
            val lp = activity.window.attributes
            lp.screenBrightness = value.coerceIn(0.05f, 1.0f)
            activity.window.attributes = lp
        }
    }

    // --- P1: AudioManager (media volume / mute) ---

    @JvmStatic
    fun getMediaVolumePercent(context: Context): Int {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return 50
        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
        val cur = am.getStreamVolume(AudioManager.STREAM_MUSIC)
        return (cur * 100 / max).coerceIn(0, 100)
    }

    @JvmStatic
    fun setMediaVolumePercent(context: Context, percent: Int) {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
        val target = (percent.coerceIn(0, 100) * max + 50) / 100
        try {
            am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
        } catch (_: Throwable) {
        }
    }

    @JvmStatic
    fun isMediaMuted(context: Context): Boolean {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        return try {
            am.isStreamMute(AudioManager.STREAM_MUSIC) ||
                am.getStreamVolume(AudioManager.STREAM_MUSIC) == 0
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun setMediaMuted(context: Context, muted: Boolean) {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        try {
            val dir = if (muted) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE
            am.adjustStreamVolume(AudioManager.STREAM_MUSIC, dir, 0)
        } catch (_: Throwable) {
        }
    }

    // --- P1: ConnectivityManager (network type) ---

    @JvmStatic
    fun getNetworkType(context: Context): String {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return "none"
        val net = cm.activeNetwork ?: return "none"
        val caps = cm.getNetworkCapabilities(net) ?: return "none"
        return when {
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
            else -> "none"
        }
    }

    // --- P1: Memory & Storage (ActivityManager + StatFs) ---

    @JvmStatic
    fun getMemoryTotalMb(context: Context): Int {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return 0
        val mi = ActivityManager.MemoryInfo()
        am.getMemoryInfo(mi)
        return (mi.totalMem / (1024L * 1024L)).toInt()
    }

    @JvmStatic
    fun getMemoryUsedMb(context: Context): Int {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return 0
        val mi = ActivityManager.MemoryInfo()
        am.getMemoryInfo(mi)
        return ((mi.totalMem - mi.availMem).coerceAtLeast(0L) / (1024L * 1024L)).toInt()
    }

    @JvmStatic
    fun getStorageTotalGb(context: Context): Double {
        return try {
            val st = StatFs(Environment.getDataDirectory().path)
            st.totalBytes / (1024.0 * 1024.0 * 1024.0)
        } catch (_: Throwable) {
            0.0
        }
    }

    @JvmStatic
    fun getStorageUsedGb(context: Context): Double {
        return try {
            val st = StatFs(Environment.getDataDirectory().path)
            (st.totalBytes - st.availableBytes).coerceAtLeast(0L) / (1024.0 * 1024.0 * 1024.0)
        } catch (_: Throwable) {
            0.0
        }
    }

    // --- P1: Notifications (NotificationListenerService) ---

    @JvmStatic
    fun isNotificationAccessGranted(context: Context): Boolean {
        val flat = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
            ?: return false
        return flat.contains(context.packageName)
    }

    @JvmStatic
    fun openNotificationAccessSettings(context: Context): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun getNotificationsJson(): String = CaelestiaNotificationListener.getNotificationsJson()
}

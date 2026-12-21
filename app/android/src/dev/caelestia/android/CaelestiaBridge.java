package dev.caelestia.android;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.drawable.Drawable;
import android.media.AudioManager;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.os.BatteryManager;
import android.os.Environment;
import android.os.StatFs;
import android.provider.Settings;
import android.view.WindowManager;
import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONObject;

public final class CaelestiaBridge {

    private static volatile String sCurrentMode = "app";
    private static final String HOME_ALIAS_CLASS = "dev.caelestia.android.HomeAlias";

    private CaelestiaBridge() {}

    public static void recordDesktopMode(String mode) {
        sCurrentMode = mode != null ? mode : "app";
    }

    public static String getDesktopMode(Context context) {
        return sCurrentMode;
    }

    public static boolean isHomeAliasEnabled(Context context) {
        ComponentName cn = new ComponentName(context, HOME_ALIAS_CLASS);
        int state = context.getPackageManager().getComponentEnabledSetting(cn);
        return state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED;
    }

    public static boolean setHomeAliasEnabled(Context context, boolean enabled) {
        try {
            ComponentName cn = new ComponentName(context, HOME_ALIAS_CLASS);
            int newState = enabled
                ? PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                : PackageManager.COMPONENT_ENABLED_STATE_DISABLED;
            context.getPackageManager().setComponentEnabledSetting(
                cn, newState, PackageManager.DONT_KILL_APP);
            return true;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static boolean isDefaultHome(Context context) {
        Intent intent = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME);
        ResolveInfo resolved = context.getPackageManager().resolveActivity(
            intent, PackageManager.MATCH_DEFAULT_ONLY);
        return resolved != null
            && resolved.activityInfo != null
            && context.getPackageName().equals(resolved.activityInfo.packageName);
    }

    public static boolean openDefaultHomeSettings(Context context) {
        try {
            Intent intent = new Intent(Settings.ACTION_HOME_SETTINGS);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(intent);
            return true;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static boolean switchToFallbackLauncher(Context context) {
        try {
            PackageManager pm = context.getPackageManager();
            Intent query = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME);
            List<ResolveInfo> candidates = pm.queryIntentActivities(query, 0);
            ResolveInfo oem = null;
            for (ResolveInfo info : candidates) {
                if (info.activityInfo != null
                    && !context.getPackageName().equals(info.activityInfo.packageName)) {
                    oem = info;
                    break;
                }
            }
            if (oem == null) {
                return false;
            }
            Intent launch = new Intent(Intent.ACTION_MAIN);
            launch.addCategory(Intent.CATEGORY_HOME);
            launch.setClassName(oem.activityInfo.packageName, oem.activityInfo.name);
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(launch);
            return true;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static String listInstalledAppsJson(Context context) {
        PackageManager pm = context.getPackageManager();
        Intent intent = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
        List<ResolveInfo> resolved = new ArrayList<>(pm.queryIntentActivities(intent, 0));
        resolved.sort(Comparator.comparing(
            info -> info.loadLabel(pm).toString().toLowerCase(Locale.ROOT)));

        JSONArray arr = new JSONArray();
        Set<String> seen = new HashSet<>();
        String selfPkg = context.getPackageName();
        for (ResolveInfo info : resolved) {
            if (info.activityInfo == null) {
                continue;
            }
            String pkg = info.activityInfo.packageName;
            if (selfPkg.equals(pkg) || !seen.add(pkg)) {
                continue;
            }
            try {
                JSONObject obj = new JSONObject();
                obj.put("label", info.loadLabel(pm).toString());
                obj.put("packageName", pkg);
                arr.put(obj);
            } catch (Throwable ignored) {
            }
        }
        return arr.toString();
    }

    public static boolean launchApp(Context context, String packageName) {
        try {
            Intent launchIntent = context.getPackageManager().getLaunchIntentForPackage(packageName);
            if (launchIntent == null) {
                return false;
            }
            launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(launchIntent);
            return true;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static byte[] getAppIconPng(Context context, String packageName, int sizePx) {
        try {
            Drawable drawable = context.getPackageManager().getApplicationIcon(packageName);
            int size = Math.max(32, Math.min(256, sizePx));
            Bitmap bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888);
            Canvas canvas = new Canvas(bmp);
            drawable.setBounds(0, 0, size, size);
            drawable.draw(canvas);
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            bmp.compress(Bitmap.CompressFormat.PNG, 90, out);
            bmp.recycle();
            return out.toByteArray();
        } catch (Throwable ignored) {
            return null;
        }
    }

    public static int getBatteryPercent(Context context) {
        Object svc = context.getSystemService(Context.BATTERY_SERVICE);
        if (svc instanceof BatteryManager) {
            int direct = ((BatteryManager) svc).getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY);
            if (direct >= 0 && direct <= 100) {
                return direct;
            }
        }
        Intent sticky = context.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        int level = sticky != null ? sticky.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) : -1;
        int scale = sticky != null ? sticky.getIntExtra(BatteryManager.EXTRA_SCALE, 100) : 100;
        return (level >= 0 && scale > 0) ? (level * 100 / scale) : 100;
    }

    public static boolean isBatteryCharging(Context context) {
        Intent sticky = context.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        int status = sticky != null ? sticky.getIntExtra(BatteryManager.EXTRA_STATUS, -1) : -1;
        return status == BatteryManager.BATTERY_STATUS_CHARGING
            || status == BatteryManager.BATTERY_STATUS_FULL;
    }

    public static void setWindowBrightness(Context context, float value) {
        if (!(context instanceof Activity)) {
            return;
        }
        Activity activity = (Activity) context;
        float clamped = Math.max(0.05f, Math.min(1.0f, value));
        activity.runOnUiThread(() -> {
            WindowManager.LayoutParams lp = activity.getWindow().getAttributes();
            lp.screenBrightness = clamped;
            activity.getWindow().setAttributes(lp);
        });
    }

    // --- P1: AudioManager (media volume / mute) ---

    public static int getMediaVolumePercent(Context context) {
        Object svc = context.getSystemService(Context.AUDIO_SERVICE);
        if (!(svc instanceof AudioManager)) {
            return 50;
        }
        AudioManager am = (AudioManager) svc;
        int max = Math.max(1, am.getStreamMaxVolume(AudioManager.STREAM_MUSIC));
        int cur = am.getStreamVolume(AudioManager.STREAM_MUSIC);
        return Math.max(0, Math.min(100, cur * 100 / max));
    }

    public static void setMediaVolumePercent(Context context, int percent) {
        Object svc = context.getSystemService(Context.AUDIO_SERVICE);
        if (!(svc instanceof AudioManager)) {
            return;
        }
        AudioManager am = (AudioManager) svc;
        int max = Math.max(1, am.getStreamMaxVolume(AudioManager.STREAM_MUSIC));
        int clamped = Math.max(0, Math.min(100, percent));
        int target = (clamped * max + 50) / 100;
        try {
            am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0);
        } catch (Throwable ignored) {
        }
    }

    public static boolean isMediaMuted(Context context) {
        Object svc = context.getSystemService(Context.AUDIO_SERVICE);
        if (!(svc instanceof AudioManager)) {
            return false;
        }
        AudioManager am = (AudioManager) svc;
        try {
            return am.isStreamMute(AudioManager.STREAM_MUSIC)
                || am.getStreamVolume(AudioManager.STREAM_MUSIC) == 0;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static void setMediaMuted(Context context, boolean muted) {
        Object svc = context.getSystemService(Context.AUDIO_SERVICE);
        if (!(svc instanceof AudioManager)) {
            return;
        }
        AudioManager am = (AudioManager) svc;
        try {
            int dir = muted ? AudioManager.ADJUST_MUTE : AudioManager.ADJUST_UNMUTE;
            am.adjustStreamVolume(AudioManager.STREAM_MUSIC, dir, 0);
        } catch (Throwable ignored) {
        }
    }

    // --- P1: ConnectivityManager (network type) ---

    public static String getNetworkType(Context context) {
        Object svc = context.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (!(svc instanceof ConnectivityManager)) {
            return "none";
        }
        ConnectivityManager cm = (ConnectivityManager) svc;
        Network net = cm.getActiveNetwork();
        if (net == null) {
            return "none";
        }
        NetworkCapabilities caps = cm.getNetworkCapabilities(net);
        if (caps == null) {
            return "none";
        }
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
            return "wifi";
        }
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) {
            return "ethernet";
        }
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
            return "cellular";
        }
        return "none";
    }

    // --- P1: Memory & Storage (ActivityManager + StatFs) ---

    public static int getMemoryTotalMb(Context context) {
        Object svc = context.getSystemService(Context.ACTIVITY_SERVICE);
        if (!(svc instanceof ActivityManager)) {
            return 0;
        }
        ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
        ((ActivityManager) svc).getMemoryInfo(mi);
        return (int) (mi.totalMem / (1024L * 1024L));
    }

    public static int getMemoryUsedMb(Context context) {
        Object svc = context.getSystemService(Context.ACTIVITY_SERVICE);
        if (!(svc instanceof ActivityManager)) {
            return 0;
        }
        ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
        ((ActivityManager) svc).getMemoryInfo(mi);
        return (int) (Math.max(0L, mi.totalMem - mi.availMem) / (1024L * 1024L));
    }

    public static double getStorageTotalGb(Context context) {
        try {
            StatFs st = new StatFs(Environment.getDataDirectory().getPath());
            return st.getTotalBytes() / (1024.0 * 1024.0 * 1024.0);
        } catch (Throwable ignored) {
            return 0.0;
        }
    }

    public static double getStorageUsedGb(Context context) {
        try {
            StatFs st = new StatFs(Environment.getDataDirectory().getPath());
            return Math.max(0L, st.getTotalBytes() - st.getAvailableBytes()) / (1024.0 * 1024.0 * 1024.0);
        } catch (Throwable ignored) {
            return 0.0;
        }
    }

    // --- P1: Notifications (NotificationListenerService) ---

    public static boolean isNotificationAccessGranted(Context context) {
        String flat = Settings.Secure.getString(
            context.getContentResolver(), "enabled_notification_listeners");
        return flat != null && flat.contains(context.getPackageName());
    }

    public static boolean openNotificationAccessSettings(Context context) {
        try {
            Intent intent = new Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(intent);
            return true;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static String getNotificationsJson() {
        return CaelestiaNotificationListener.getNotificationsJson();
    }
}

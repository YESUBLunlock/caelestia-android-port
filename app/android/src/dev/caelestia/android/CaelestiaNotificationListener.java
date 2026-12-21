package dev.caelestia.android;

import android.app.Notification;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.service.notification.NotificationListenerService;
import android.service.notification.StatusBarNotification;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import org.json.JSONArray;
import org.json.JSONObject;

public class CaelestiaNotificationListener extends NotificationListenerService {

    private static volatile boolean sConnected = false;
    private static final CopyOnWriteArrayList<JSONObject> sEntries = new CopyOnWriteArrayList<>();

    @Override
    public void onListenerConnected() {
        super.onListenerConnected();
        sConnected = true;
        refreshActive();
    }

    @Override
    public void onListenerDisconnected() {
        super.onListenerDisconnected();
        sConnected = false;
        sEntries.clear();
    }

    @Override
    public void onNotificationPosted(StatusBarNotification sbn) {
        refreshActive();
    }

    @Override
    public void onNotificationRemoved(StatusBarNotification sbn) {
        refreshActive();
    }

    private void refreshActive() {
        StatusBarNotification[] current;
        try {
            current = getActiveNotifications();
        } catch (Throwable ignored) {
            return;
        }
        if (current == null) {
            sEntries.clear();
            return;
        }

        List<StatusBarNotification> filtered = new ArrayList<>();
        for (StatusBarNotification sbn : current) {
            if (sbn != null && !sbn.isOngoing()) {
                filtered.add(sbn);
            }
        }
        filtered.sort(Comparator.comparingLong(StatusBarNotification::getPostTime).reversed());

        PackageManager pm = getApplicationContext().getPackageManager();
        List<JSONObject> next = new ArrayList<>();
        int limit = Math.min(filtered.size(), 30);
        for (int i = 0; i < limit; i++) {
            StatusBarNotification sbn = filtered.get(i);
            Notification notif = sbn.getNotification();
            Bundle extras = notif != null ? notif.extras : null;
            CharSequence titleCs = extras != null ? extras.getCharSequence(Notification.EXTRA_TITLE) : null;
            CharSequence bodyCs = extras != null ? extras.getCharSequence(Notification.EXTRA_TEXT) : null;
            String title = titleCs != null ? titleCs.toString() : "";
            String body = bodyCs != null ? bodyCs.toString() : "";
            if (title.isEmpty() && body.isEmpty()) {
                continue;
            }
            String pkg = sbn.getPackageName();
            String appName = pkg;
            try {
                ApplicationInfo ai = pm.getApplicationInfo(pkg, 0);
                appName = pm.getApplicationLabel(ai).toString();
            } catch (Throwable ignored) {
            }
            try {
                JSONObject obj = new JSONObject();
                obj.put("key", sbn.getKey());
                obj.put("packageName", pkg);
                obj.put("appName", appName);
                obj.put("title", title);
                obj.put("body", body);
                obj.put("timestamp", sbn.getPostTime());
                next.add(obj);
            } catch (Throwable ignored) {
            }
        }
        sEntries.clear();
        sEntries.addAll(next);
    }

    public static boolean isConnected() {
        return sConnected;
    }

    public static String getNotificationsJson() {
        JSONArray arr = new JSONArray();
        for (JSONObject obj : sEntries) {
            arr.put(obj);
        }
        return arr.toString();
    }
}

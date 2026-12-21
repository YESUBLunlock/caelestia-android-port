package dev.caelestia.android;

import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import java.util.Set;
import org.qtproject.qt.android.bindings.QtActivity;

public class MainActivity extends QtActivity {

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        CaelestiaBridge.recordDesktopMode(resolveMode(getIntent()));
        Window w = getWindow();
        if (w != null) {
            View decor = w.getDecorView();
            if (decor != null) {
                decor.post(this::applyImmersiveMode);
            }
        }
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        CaelestiaBridge.recordDesktopMode(resolveMode(intent));
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) {
            applyImmersiveMode();
        }
    }

    protected String resolveMode(Intent intent) {
        if (intent == null) {
            return "app";
        }
        Set<String> cats = intent.getCategories();
        if (cats == null) {
            return "app";
        }
        if (cats.contains(Intent.CATEGORY_SECONDARY_HOME)) {
            return "secondary";
        }
        if (cats.contains(Intent.CATEGORY_HOME)) {
            return "home";
        }
        return "app";
    }

    @SuppressWarnings("deprecation")
    private void applyImmersiveMode() {
        try {
            Window w = getWindow();
            if (w == null) {
                return;
            }
            View decor = w.getDecorView();
            if (decor == null) {
                return;
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                w.setDecorFitsSystemWindows(false);
                WindowInsetsController controller = w.getInsetsController();
                if (controller != null) {
                    controller.hide(WindowInsets.Type.statusBars() | WindowInsets.Type.navigationBars());
                    controller.setSystemBarsBehavior(
                        WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
                }
            } else {
                decor.setSystemUiVisibility(
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                        | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_FULLSCREEN);
            }
        } catch (Throwable ignored) {
        }
    }
}

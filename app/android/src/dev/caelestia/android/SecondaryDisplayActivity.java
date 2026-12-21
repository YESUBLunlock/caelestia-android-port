package dev.caelestia.android;

import android.content.Intent;

public class SecondaryDisplayActivity extends MainActivity {
    @Override
    protected String resolveMode(Intent intent) {
        return "secondary";
    }
}

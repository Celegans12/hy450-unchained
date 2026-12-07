/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.app.Application;
import android.util.Log;

/**
 * Persistent app (system uid): started by the system at boot and kept alive, so auto keystone
 * runs without a boot receiver or a foreground service. SurfaceFlinger already restores the
 * manual corners from persist.display.keystone_* on its own; this only adds the tilt.
 */
public class KeystoneApp extends Application {
    private AutoKeystone mAuto;

    @Override
    public void onCreate() {
        super.onCreate();
        mAuto = new AutoKeystone(this);
        if (Keystone.current() == null) {
            Log.w(Keystone.TAG, "SurfaceFlinger has no keystone transaction (patches 0020/0021 missing)");
        }
        if (Keystone.autoEnabled()) {
            if (mAuto.available()) mAuto.start();
            else Log.w(Keystone.TAG, "auto keystone is on but no accelerometer was found");
        }
    }

    AutoKeystone auto() {
        return mAuto;
    }

    /** Turns auto keystone on/off and sends the matching corners. */
    void setAuto(boolean on) {
        Keystone.setAutoEnabled(on);
        if (on && mAuto.available()) {
            mAuto.start();
            mAuto.poke();
        } else {
            mAuto.stop();
            Keystone.apply(Keystone.loadManual());
        }
    }
}

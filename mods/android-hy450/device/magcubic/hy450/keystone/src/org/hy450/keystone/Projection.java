/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.os.SystemProperties;
import android.util.Log;

/**
 * Projection mode (mounting), stock's "Projection mode" with the same four entries (wiki/projection.md).
 *
 * The mode lives in persist.sys.hy450.projection (front | rear | ceiling | ceiling-rear; unset = front).
 * init (init.hy450.projection.rc) writes it to the display driver's sysfs "projection" at boot and on every
 * change; the driver (kernel patch 0930) mirrors the panel output in the display firmware and flips the UI
 * channel, so the whole picture - UI, video, HDMI - turns, at no GPU cost.
 *
 * Mirror bits as the firmware takes them: bit 0 horizontal, bit 1 vertical.
 *   front 0, rear 1 (H), ceiling 3 (H+V = turned 180 degrees), ceiling-rear 2 (V).
 */
public final class Projection {
    public static final String PROP = "persist.sys.hy450.projection";
    public static final String[] IDS = {"front", "rear", "ceiling", "ceiling-rear"};
    public static final String[] LABELS = {
        "Front (table)", "Rear (behind the screen)", "Ceiling, front", "Ceiling, rear"
    };
    public static final String[] HINTS = {
        "Projector on a table in front of the screen",
        "Projector behind a back-projection screen: picture mirrored left-right",
        "Projector upside down on the ceiling: picture turned by 180 degrees",
        "Upside down behind a back-projection screen: picture flipped top-bottom"
    };
    static final int MIRROR_H = 1, MIRROR_V = 2;
    private static final int[] BITS = {0, MIRROR_H, MIRROR_H | MIRROR_V, MIRROR_V};

    private Projection() {}

    /** Index into IDS of the saved mode (front when unset or unknown). */
    public static int current() {
        return index(SystemProperties.get(PROP, IDS[0]));
    }

    static int index(String id) {
        for (int i = 0; i < IDS.length; i++) if (IDS[i].equals(id)) return i;
        return 0;
    }

    static int bits(int mode) {
        return BITS[mode];
    }

    /**
     * Whether SurfaceFlinger must mirror the UI left-right for this mode. The display firmware's H
     * mirror reaches only the video plane and the UI channel has no H mirror bit (stage A,
     * 2026-12-12), so rear and ceiling-front get it from the GPU (forces GPU composition).
     */
    static boolean uiMirrorH(int mode) {
        return (BITS[mode] & MIRROR_H) != 0;
    }

    /**
     * Switches to mode {@code to}: saves the property (init applies it) and moves the manual keystone
     * corners with the picture, so a correction stays where it is on the wall (stock does the same,
     * KeystoneUtils.setKeystoneNormalXY): the keystone warp is drawn before the mirror, so after a
     * horizontal mirror the left corners' insets belong to the right ones, after a vertical flip the
     * top's to the bottom. Auto keystone needs nothing: its tilt correction is symmetric left-right, and
     * upside down the accelerometer's forward axis keeps its sign (see wiki/projection.md).
     */
    public static void set(int from, int to, KeystoneApp app) {
        if (from == to) return;
        float[] m = remap(Keystone.loadManual(), bits(from) ^ bits(to));
        Keystone.saveManual(m);
        SystemProperties.set(PROP, IDS[to]);
        if (!Keystone.applyMirror(uiMirrorH(to)) && uiMirrorH(to)) {
            Log.w(Keystone.TAG, "SurfaceFlinger has no mirror transaction: UI not mirrored");
        }
        if (app != null && Keystone.autoEnabled() && app.auto().available()) {
            app.auto().poke();
        } else {
            Keystone.apply(m);
        }
        Log.i(Keystone.TAG, "projection " + IDS[from] + " -> " + IDS[to]);
    }

    /** Corner insets after a mirror (LBx, LBy, LTx, LTy, RTx, RTy, RBx, RBy order). */
    static float[] remap(float[] v, int mirror) {
        float[] r = v.clone();
        if ((mirror & MIRROR_H) != 0) {
            swap(r, Keystone.LBX, Keystone.RBX);
            swap(r, Keystone.LBY, Keystone.RBY);
            swap(r, Keystone.LTX, Keystone.RTX);
            swap(r, Keystone.LTY, Keystone.RTY);
        }
        if ((mirror & MIRROR_V) != 0) {
            swap(r, Keystone.LBX, Keystone.LTX);
            swap(r, Keystone.LBY, Keystone.LTY);
            swap(r, Keystone.RBX, Keystone.RTX);
            swap(r, Keystone.RBY, Keystone.RTY);
        }
        return r;
    }

    private static void swap(float[] a, int i, int j) {
        float t = a[i];
        a[i] = a[j];
        a[j] = t;
    }
}

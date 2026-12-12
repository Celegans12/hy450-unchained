/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.os.IBinder;
import android.os.Parcel;
import android.os.RemoteException;
import android.os.ServiceManager;
import android.os.SystemProperties;
import android.util.Log;

/**
 * Keystone state and the link to SurfaceFlinger (our frameworks/native patches 0020/0021).
 *
 * Insets: 8 values, per corner, as fractions of the width/height pointing into the picture,
 * order LBx, LBy, LTx, LTy, RTx, RTy, RBx, RBy (the stock transaction 1050 layout).
 *
 * The manual corners are kept, like stock, in persist.display.keystone_* as thousandths;
 * SurfaceFlinger reads them at boot. With auto keystone on, the value sent to SurfaceFlinger is
 * auto (from the tilt) + manual (a trim on top), the stock behaviour with persist.sys.zoom.value.
 */
public final class Keystone {
    static final String TAG = "HY450Keystone";

    public static final int LBX = 0, LBY = 1, LTX = 2, LTY = 3, RTX = 4, RTY = 5, RBX = 6, RBY = 7;

    static final String[] PROPS = {
        "persist.display.keystone_lbx", "persist.display.keystone_lby",
        "persist.display.keystone_ltx", "persist.display.keystone_lty",
        "persist.display.keystone_rtx", "persist.display.keystone_rty",
        "persist.display.keystone_rbx", "persist.display.keystone_rby",
    };
    /** "1" = auto keystone from the accelerometer. */
    static final String PROP_AUTO = "persist.display.keystone_auto";
    /** Level pitch of this unit in degrees (set by "calibrate level"), subtracted from the tilt. */
    static final String PROP_ZERO = "persist.display.keystone_zero";
    /** Extra pitch trim in degrees (stock persist.sys.keystone_offset). */
    static final String PROP_OFFSET = "persist.display.keystone_offset";
    /** Throw ratio: distance / picture width. Default from stock DU_LR_V 38.97 deg (see wiki). */
    static final String PROP_THROW = "persist.display.keystone_throw";
    /** Lens shift: picture centre above the lens axis, in half heights (stock HOSTPER, 0 here). */
    static final String PROP_SHIFT = "persist.display.keystone_shift";
    /** Accelerometer axis map "fwd,side,up", each [+-]x|y|z. */
    static final String PROP_AXES = "persist.display.keystone_axes";

    // Same limits as SurfaceFlinger's patch 0021.
    static final float MAX_INSET = 0.45f;
    static final float MAX_PAIR = 0.9f;

    private static final int TRANSACT_SET = 1050;
    private static final int TRANSACT_GET = 1051;
    /** Projection mode: mirror the composed frame left-right (patches-pending SF mirror patch). */
    private static final int TRANSACT_MIRROR = 1052;
    private static IBinder sFlinger;

    private Keystone() {}

    /** Manual corners from the properties (thousandths -> fractions). */
    public static float[] loadManual() {
        float[] v = new float[8];
        for (int i = 0; i < 8; i++) {
            v[i] = Math.max(0, Math.min(1000, SystemProperties.getInt(PROPS[i], 0))) / 1000f;
        }
        return v;
    }

    public static void saveManual(float[] v) {
        for (int i = 0; i < 8; i++) {
            String s = Integer.toString(Math.round(v[i] * 1000f));
            if (!s.equals(SystemProperties.get(PROPS[i], "0"))) SystemProperties.set(PROPS[i], s);
        }
    }

    /** Clamps in place to what SurfaceFlinger accepts. */
    public static float[] clamp(float[] v) {
        for (int i = 0; i < 8; i++) {
            if (!(v[i] >= 0)) v[i] = 0; // also NaN
            if (v[i] > MAX_INSET) v[i] = MAX_INSET;
        }
        clampPair(v, LTX, RTX); // top edge
        clampPair(v, LBX, RBX); // bottom edge
        clampPair(v, LTY, LBY); // left edge
        clampPair(v, RTY, RBY); // right edge
        return v;
    }

    private static void clampPair(float[] v, int a, int b) {
        float sum = v[a] + v[b];
        if (sum > MAX_PAIR) {
            float k = MAX_PAIR / sum;
            v[a] *= k;
            v[b] *= k;
        }
    }

    public static float[] sum(float[] a, float[] b) {
        float[] r = new float[8];
        for (int i = 0; i < 8; i++) r[i] = a[i] + b[i];
        return clamp(r);
    }

    /** Sends the insets to SurfaceFlinger (live, not persisted). */
    public static boolean apply(float[] v) {
        float[] c = clamp(v.clone());
        try {
            if (sFlinger == null) sFlinger = ServiceManager.getService("SurfaceFlinger");
            if (sFlinger == null) {
                Log.w(TAG, "no SurfaceFlinger");
                return false;
            }
            Parcel data = Parcel.obtain();
            Parcel reply = Parcel.obtain();
            try {
                data.writeInterfaceToken("android.ui.ISurfaceComposer");
                for (float f : c) data.writeFloat(f);
                sFlinger.transact(TRANSACT_SET, data, reply, 0);
                return true;
            } finally {
                data.recycle();
                reply.recycle();
            }
        } catch (RemoteException | SecurityException e) {
            Log.w(TAG, "transaction 1050 failed", e);
            sFlinger = null;
            return false;
        }
    }

    /** What SurfaceFlinger currently uses, or null if it has no keystone support (no patch). */
    public static float[] current() {
        try {
            if (sFlinger == null) sFlinger = ServiceManager.getService("SurfaceFlinger");
            if (sFlinger == null) return null;
            Parcel data = Parcel.obtain();
            Parcel reply = Parcel.obtain();
            try {
                data.writeInterfaceToken("android.ui.ISurfaceComposer");
                if (!sFlinger.transact(TRANSACT_GET, data, reply, 0)) return null;
                if (reply.dataAvail() < 8 * 4) return null;
                float[] v = new float[8];
                for (int i = 0; i < 8; i++) v[i] = reply.readFloat();
                return v;
            } finally {
                data.recycle();
                reply.recycle();
            }
        } catch (RemoteException | SecurityException e) {
            sFlinger = null;
            return null;
        }
    }

    /**
     * Tells SurfaceFlinger whether to mirror the frame left-right (projection modes rear and
     * ceiling-front: the UI channel has no hardware H mirror). SurfaceFlinger also reads
     * persist.sys.hy450.projection at boot. False if SurfaceFlinger lacks the transaction.
     */
    public static boolean applyMirror(boolean on) {
        try {
            if (sFlinger == null) sFlinger = ServiceManager.getService("SurfaceFlinger");
            if (sFlinger == null) return false;
            Parcel data = Parcel.obtain();
            Parcel reply = Parcel.obtain();
            try {
                data.writeInterfaceToken("android.ui.ISurfaceComposer");
                data.writeInt(on ? 1 : 0);
                if (!sFlinger.transact(TRANSACT_MIRROR, data, reply, 0)) return false;
                return reply.dataAvail() >= 4 && reply.readInt() == (on ? 1 : 0);
            } finally {
                data.recycle();
                reply.recycle();
            }
        } catch (RemoteException | SecurityException e) {
            Log.w(TAG, "transaction 1052 failed", e);
            sFlinger = null;
            return false;
        }
    }

    public static boolean isZero(float[] v) {
        for (float f : v) if (f != 0f) return false;
        return true;
    }

    static boolean autoEnabled() {
        return SystemProperties.getBoolean(PROP_AUTO, false);
    }

    static void setAutoEnabled(boolean on) {
        SystemProperties.set(PROP_AUTO, on ? "1" : "0");
    }

    static double getDouble(String prop, double def) {
        try {
            return Double.parseDouble(SystemProperties.get(prop, Double.toString(def)));
        } catch (NumberFormatException e) {
            return def;
        }
    }
}

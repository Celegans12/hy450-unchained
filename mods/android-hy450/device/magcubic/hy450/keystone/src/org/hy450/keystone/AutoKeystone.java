/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.content.Context;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.PowerManager;
import android.os.SystemProperties;
import android.util.Log;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

/**
 * Auto keystone: polls the board accelerometer (Sensortek STK8BA5x, mainline IIO driver
 * stk8ba50, /sys/bus/iio/devices/iio:deviceN/in_accel_{x,y,z}_raw; Android has no sensors HAL
 * on this build) four times a second, filters the pitch, and once the projector has been still
 * for about a second at a new angle, sends auto + manual corners to SurfaceFlinger.
 */
final class AutoKeystone {
    private static final long PERIOD_MS = 250;
    private static final double EMA = 0.35;          // low-pass weight of a new sample
    private static final double STILL_DEG = 0.25;    // per-tick change that still counts as still
    private static final int STILL_TICKS = 4;         // ~1 s still before applying
    private static final double APPLY_DEG = 0.3;     // ignore smaller changes (no hunting)
    private static final double DEADBAND_DEG = 0.5;  // |pitch| below this = level
    private static final double MAX_DEG = 40;

    private final Context mContext;
    private final HandlerThread mThread = new HandlerThread("hy450-keystone");
    private Handler mHandler;
    private File mDir;
    private boolean mRunning;

    private double mPitch = Double.NaN;  // filtered, calibrated
    private double mLastTick = Double.NaN;
    private int mStill;
    private double mApplied = Double.NaN;
    private volatile double mRawPitch = Double.NaN; // filtered, before zero/offset (for calibration)
    private volatile float[] mAutoInsets = new float[8];

    AutoKeystone(Context context) {
        mContext = context;
        mThread.start();
        mHandler = new Handler(mThread.getLooper());
    }

    /** The accelerometer's IIO directory, or null. persist.display.keystone_iio overrides. */
    static File findAccelerometer() {
        String forced = SystemProperties.get("persist.display.keystone_iio", "");
        if (!forced.isEmpty()) {
            File f = new File(forced);
            return new File(f, "in_accel_x_raw").canRead() ? f : null;
        }
        File[] devs = new File("/sys/bus/iio/devices").listFiles();
        if (devs == null) return null;
        for (File d : devs) {
            String name = readTrim(new File(d, "name"));
            if (name != null && name.startsWith("stk8ba") && new File(d, "in_accel_x_raw").canRead()) {
                return d;
            }
        }
        // Any other 3-axis accelerometer (the HY310/HY320 boards use st_accel parts).
        for (File d : devs) {
            if (new File(d, "in_accel_x_raw").canRead() && new File(d, "in_accel_z_raw").canRead()) {
                return d;
            }
        }
        return null;
    }

    boolean available() {
        if (mDir == null) mDir = findAccelerometer();
        return mDir != null;
    }

    synchronized void start() {
        if (mRunning || !available()) return;
        mRunning = true;
        mPitch = Double.NaN;
        mApplied = Double.NaN;
        mStill = 0;
        Log.i(Keystone.TAG, "auto keystone on, accelerometer " + mDir);
        mHandler.post(mTick);
    }

    synchronized void stop() {
        mRunning = false;
        mHandler.removeCallbacks(mTick);
        mAutoInsets = new float[8];
    }

    /** Re-apply now (after a manual trim, a zero or an option change). */
    void poke() {
        mHandler.post(() -> {
            mApplied = Double.NaN;
            mStill = STILL_TICKS;
            if (!Double.isNaN(mPitch)) applyPitch(mPitch);
        });
    }

    /** Current filtered pitch before zero/offset, or NaN; used by "calibrate level". */
    double rawPitch() {
        return mRawPitch;
    }

    /** The auto part of the corners last sent (zeros when auto keystone is off). */
    synchronized float[] autoInsets() {
        return mRunning ? mAutoInsets.clone() : new float[8];
    }

    /** Current calibrated pitch, or NaN. */
    double pitch() {
        return mPitch;
    }

    private final Runnable mTick = new Runnable() {
        @Override
        public void run() {
            synchronized (AutoKeystone.this) {
                if (!mRunning) return;
            }
            PowerManager pm = mContext.getSystemService(PowerManager.class);
            if (pm == null || pm.isInteractive()) sample();
            mHandler.postDelayed(this, PERIOD_MS);
        }
    };

    private void sample() {
        double[] g = readAxes();
        if (g == null) return;
        double raw = TiltModel.pitchDegrees(g[0], g[1], g[2]);
        mRawPitch = Double.isNaN(mRawPitch) ? raw : mRawPitch + EMA * (raw - mRawPitch);
        double p = mRawPitch - Keystone.getDouble(Keystone.PROP_ZERO, 0)
                + Keystone.getDouble(Keystone.PROP_OFFSET, 0);
        if (Math.abs(p) < DEADBAND_DEG) p = 0;
        p = Math.max(-MAX_DEG, Math.min(MAX_DEG, p));

        boolean still = !Double.isNaN(mLastTick) && Math.abs(p - mLastTick) < STILL_DEG;
        mLastTick = p;
        mStill = still ? mStill + 1 : 0;
        mPitch = p;
        if (mStill >= STILL_TICKS && (Double.isNaN(mApplied) || Math.abs(p - mApplied) >= APPLY_DEG)) {
            applyPitch(p);
        }
    }

    private void applyPitch(double p) {
        double[] auto = TiltModel.insetsForPitch(p,
                Keystone.getDouble(Keystone.PROP_THROW, 0.618),
                Keystone.getDouble(Keystone.PROP_SHIFT, 0));
        float[] a = new float[8];
        for (int i = 0; i < 8; i++) a[i] = (float) auto[i];
        mAutoInsets = a;
        if (Keystone.apply(Keystone.sum(a, Keystone.loadManual()))) {
            mApplied = p;
            Log.i(Keystone.TAG, String.format("auto keystone: pitch %.2f deg", p));
        }
    }

    /** {fwd, side, up} after the axis map persist.display.keystone_axes (default "+y,+x,+z"). */
    private double[] readAxes() {
        double x, y, z;
        try {
            x = Double.parseDouble(readTrim(new File(mDir, "in_accel_x_raw")));
            y = Double.parseDouble(readTrim(new File(mDir, "in_accel_y_raw")));
            z = Double.parseDouble(readTrim(new File(mDir, "in_accel_z_raw")));
        } catch (NullPointerException | NumberFormatException e) {
            return null;
        }
        String[] map = SystemProperties.get(Keystone.PROP_AXES, "+y,+x,+z").split(",");
        if (map.length != 3) map = new String[] {"+y", "+x", "+z"};
        double[] out = new double[3];
        for (int i = 0; i < 3; i++) {
            String m = map[i].trim();
            double sign = m.startsWith("-") ? -1 : 1;
            char axis = m.isEmpty() ? 'x' : m.charAt(m.length() - 1);
            out[i] = sign * (axis == 'x' ? x : axis == 'y' ? y : z);
        }
        return out;
    }

    private static String readTrim(File f) {
        try {
            return new String(Files.readAllBytes(f.toPath()), StandardCharsets.US_ASCII).trim();
        } catch (IOException | SecurityException e) {
            return null;
        }
    }
}

package org.hy450.picture;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemProperties;
import android.util.Log;

/**
 * Keeps the settings (device-protected SharedPreferences: available before the first unlock) and hands the
 * effective values to the display path through properties:
 *
 *   sys.hy450.pq.<ui|hdmi>          live curve while a slider moves (drm_hwcomposer prefers it)
 *   persist.sys.hy450.pq.<ui|hdmi>  the curve that survives a reboot (init restores it before the UI starts)
 *   sys.hy450.pq.hdmiv / persist.sys.hy450.pq.hdmiv   saturation, hue, sharpness, NR... for HY450Hdmi
 *   persist.sys.hy450.pq.enable     "0" = picture processing off (identity LUT, neutral shader)
 *
 * A move writes the live property at once and the persisted one 1.5 s after the last move, so holding a key does
 * not rewrite /data/property for every step.
 */
public final class PictureStore {
    private static final String TAG = "HY450Picture";
    private static final long PERSIST_DELAY_MS = 1500;

    private final SharedPreferences mPrefs;
    private final Handler mHandler = new Handler(Looper.getMainLooper());
    private final Runnable mPersist = this::persistNow;

    public PictureStore(Context context) {
        Context dp = context.createDeviceProtectedStorageContext();
        mPrefs = dp.getSharedPreferences("picture", Context.MODE_PRIVATE);
    }

    /** The source on the panel now (HY450Hdmi sets it while it shows the input). */
    public static String shownSource() {
        return PictureModel.SOURCE_HDMI.equals(SystemProperties.get("sys.hy450.pq.source"))
                ? PictureModel.SOURCE_HDMI : PictureModel.SOURCE_UI;
    }

    public String mode(String source) {
        String m = mPrefs.getString(source + ".mode", "standard");
        for (String known : PictureModel.modes(source)) if (known.equals(m)) return m;
        return "standard";
    }

    public void setMode(String source, String mode) {
        mPrefs.edit().putString(source + ".mode", mode).apply();
        publish(source);
    }

    public int[] values(String source, String mode) {
        int[] v = PictureModel.defaults(mode);
        for (int i = 0; i < PictureModel.COUNT; i++) {
            v[i] = PictureModel.clamp(i, mPrefs.getInt(source + "." + mode + "." + PictureModel.KEYS[i], v[i]));
        }
        return v;
    }

    public void setValue(String source, String mode, int index, int value) {
        mPrefs.edit().putInt(source + "." + mode + "." + PictureModel.KEYS[index], PictureModel.clamp(index, value))
                .apply();
        publish(source);
    }

    /** Back to the stock preset for this mode. */
    public void resetMode(String source, String mode) {
        SharedPreferences.Editor e = mPrefs.edit();
        for (String k : PictureModel.KEYS) e.remove(source + "." + mode + "." + k);
        e.apply();
        publish(source);
    }

    public boolean enabled() {
        return !"0".equals(SystemProperties.get("persist.sys.hy450.pq.enable"));
    }

    public void setEnabled(boolean on) {
        SystemProperties.set("persist.sys.hy450.pq.enable", on ? "1" : "0");
    }

    /** Writes the live properties for one source and schedules the persisted ones. */
    public void publish(String source) {
        int[] v = values(source, mode(source));
        set("sys.hy450.pq." + source, PictureModel.curveSpec(v));
        if (PictureModel.SOURCE_HDMI.equals(source)) set("sys.hy450.pq.hdmiv", PictureModel.videoSpec(v));
        mHandler.removeCallbacks(mPersist);
        mHandler.postDelayed(mPersist, PERSIST_DELAY_MS);
    }

    /** Persists both sources now and drops the live overrides (the persisted values are the same). */
    public void persistNow() {
        mHandler.removeCallbacks(mPersist);
        for (String source : new String[] {PictureModel.SOURCE_UI, PictureModel.SOURCE_HDMI}) {
            int[] v = values(source, mode(source));
            set("persist.sys.hy450.pq." + source, PictureModel.curveSpec(v));
            if (PictureModel.SOURCE_HDMI.equals(source)) {
                set("persist.sys.hy450.pq.hdmiv", PictureModel.videoSpec(v));
            }
        }
        set("sys.hy450.pq.ui", "");
        set("sys.hy450.pq.hdmi", "");
        set("sys.hy450.pq.hdmiv", "");
    }

    private static void set(String key, String value) {
        if (value.equals(SystemProperties.get(key))) return;
        try {
            SystemProperties.set(key, value);
        } catch (RuntimeException e) {
            Log.e(TAG, "cannot set " + key + " (SELinux? see picture/sepolicy)", e);
        }
    }
}

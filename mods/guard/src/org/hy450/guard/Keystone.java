package org.hy450.guard;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.IBinder;
import android.os.Parcel;
import android.util.Log;

/**
 * Manual 4-corner keystone through SurfaceFlinger transact 1050 (re/guard2/REPORT.md).
 * Values are inward insets in thousandths of the panel, order LBx,LBy,LTx,LTy,RTx,RTy,RBx,RBy.
 * SurfaceFlinger persists them itself in persist.display.keystone_*; we also write
 * persist.sys.zoom.value, the base the vendor auto-keystone adds its tilt correction to.
 */
final class Keystone {
    static final String[] KEYS = {"lbx", "lby", "ltx", "lty", "rtx", "rty", "rbx", "rby"};
    static final String[] LABELS = {"Bottom-left  X", "Bottom-left  Y", "Top-left  X", "Top-left  Y",
                                    "Top-right  X", "Top-right  Y", "Bottom-right  X", "Bottom-right  Y"};
    static final int MAX = 1000;

    private Keystone() {}

    static int[] current() {
        int[] v = new int[8];
        for (int i = 0; i < 8; i++) {
            try { v[i] = Integer.parseInt(Guard.prop("persist.display.keystone_" + KEYS[i]).trim()); }
            catch (Exception e) { v[i] = 0; }
        }
        return v;
    }

    /** Vendor limits: each >= 0; opposite-side insets on the same axis may not exceed MAX together. */
    static boolean valid(int[] v) {
        for (int x : v) if (x < 0 || x > MAX) return false;
        return v[2] + v[4] <= MAX      // LTx + RTx
            && v[0] + v[6] <= MAX      // LBx + RBx
            && v[3] + v[1] <= MAX      // LTy + LBy
            && v[5] + v[7] <= MAX;     // RTy + RBy
    }

    static boolean apply(int[] v) {
        if (!valid(v)) return false;
        Parcel p = Parcel.obtain();
        try {
            IBinder sf = (IBinder) Class.forName("android.os.ServiceManager")
                .getMethod("getService", String.class).invoke(null, "SurfaceFlinger");
            p.writeInterfaceToken("android.ui.ISurfaceComposer");
            for (int x : v) p.writeFloat(x * 0.001f);
            sf.transact(1050, p, null, IBinder.FLAG_ONEWAY);
            StringBuilder z = new StringBuilder();
            for (int i = 0; i < 8; i++) z.append(i == 0 ? "" : ",").append(v[i]);
            Guard.setProp("persist.sys.zoom.value", z.toString());
            return true;
        } catch (Exception e) {
            Log.e(Guard.TAG, "keystone apply failed", e);
            return false;
        } finally {
            p.recycle();
        }
    }

    static void saveProfile(Context c, int slot, int[] v) {
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < 8; i++) s.append(i == 0 ? "" : ",").append(v[i]);
        Guard.prefs(c).edit().putString("keystone_profile_" + slot, s.toString()).commit();
    }

    static int[] loadProfile(Context c, int slot) {
        String s = Guard.prefs(c).getString("keystone_profile_" + slot, null);
        if (s == null) return null;
        String[] f = s.split(",");
        if (f.length != 8) return null;
        int[] v = new int[8];
        try { for (int i = 0; i < 8; i++) v[i] = Integer.parseInt(f[i]); } catch (Exception e) { return null; }
        return v;
    }
}

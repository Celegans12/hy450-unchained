package org.hy450.guard;

import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.system.Os;
import android.system.StructStat;
import android.util.Log;

import java.lang.reflect.Method;
import java.util.List;

/** Core hardening logic. Runs as the system uid (platform-signed, sharedUserId=android.uid.system). */
public final class Guard {
    static final String TAG = "HY450Guard";

    /** Packages kept disabled (pm disable-user equivalent). Re-enable via `pm enable <pkg>` after uninstalling Guard. */
    static final String[] BLOCK = {
        "com.htc.storeos",                 // app store with a server-driven silent install channel (no BADBOX code found)
        "com.htc.htcotaupdate",            // vendor OTA updater (plain HTTP, triplesai)
        "android.rockchip.update.service", // second, disguised updater
        "com.htc.expandsdk",               // vendor SDK (re/malware/REPORT.md: no plugin loader found)
        "com.htc.eventuploadservice",      // telemetry uploader
        "com.htc.closedialog",
        "com.hy.storeos",                  // renamed variants seen on HY450 Max
        "com.hy.hyotaupdate",
    };
    /** Any package with one of these prefixes is disabled too (residential-proxy / ad SDKs). */
    static final String[] BLOCK_PREFIX = { "com.hotack." };

    static final String MMC = "/dev/block/mmcblk0";
    static final String PREFS = "guard";
    static final String K_MMC = "tighten_mmc";   // default true
    static final String K_QW = "stop_qw";        // default false
    static final String K_POWER = "power_menu";  // default true: power key short press -> PowerActivity
    static final String POWER_PKG = "org.hy450.guard";
    static final String POWER_CLS = "org.hy450.guard.PowerActivity";
    static final String VENDOR_POWER_PKG = "com.htc.closedialog";

    private Guard() {}

    static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    static boolean isBlocked(String pkg) {
        for (String b : BLOCK) if (b.equals(pkg)) return true;
        for (String p : BLOCK_PREFIX) if (pkg.startsWith(p)) return true;
        return false;
    }

    /** Apply all protections; returns a human-readable report. */
    static String apply(Context c) {
        StringBuilder r = new StringBuilder();
        PackageManager pm = c.getPackageManager();
        List<ApplicationInfo> apps = pm.getInstalledApplications(PackageManager.GET_DISABLED_COMPONENTS
                | PackageManager.GET_UNINSTALLED_PACKAGES);
        int disabledNow = 0, alreadyOff = 0;
        for (ApplicationInfo ai : apps) {
            if (!isBlocked(ai.packageName)) continue;
            disabledNow += disable(pm, ai.packageName, r) ? 1 : 0;
            alreadyOff += 1;
        }
        r.append("Blocked packages present: ").append(alreadyOff)
         .append(", newly disabled: ").append(disabledNow).append('\n');

        SharedPreferences p = prefs(c);
        if (p.getBoolean(K_MMC, true)) r.append(tightenMmc()).append('\n');
        else r.append("mmcblk0 tightening: off\n");
        if (p.getBoolean(K_QW, false)) r.append(stopQw()).append('\n');
        else r.append("qw root daemon: left running (switch is off)\n");
        r.append(applyPowerKey(p.getBoolean(K_POWER, true))).append('\n');

        String out = r.toString();
        Log.i(TAG, out);
        return out;
    }

    /** @return true if the state changed. */
    static boolean disable(PackageManager pm, String pkg, StringBuilder r) {
        try {
            int s = pm.getApplicationEnabledSetting(pkg);
            if (s == PackageManager.COMPONENT_ENABLED_STATE_DISABLED_USER
                    || s == PackageManager.COMPONENT_ENABLED_STATE_DISABLED) {
                r.append("  ok (already disabled): ").append(pkg).append('\n');
                return false;
            }
            pm.setApplicationEnabledSetting(pkg, PackageManager.COMPONENT_ENABLED_STATE_DISABLED_USER, 0);
            r.append("  DISABLED: ").append(pkg).append('\n');
            return true;
        } catch (Exception e) {
            r.append("  error on ").append(pkg).append(": ").append(e).append('\n');
            return false;
        }
    }

    /** /dev/block/mmcblk0 ships as 0666 owned by system; drop world access (0660). ueventd restores it on reboot if Guard is removed. */
    static String tightenMmc() {
        try {
            StructStat st = Os.stat(MMC);
            int mode = st.st_mode & 07777;
            if ((mode & 0006) == 0) return String.format("mmcblk0: ok (mode %o)", mode);
            Os.chmod(MMC, 0660);
            int now = Os.stat(MMC).st_mode & 07777;
            return String.format("mmcblk0: tightened %o -> %o", mode, now);
        } catch (Exception e) {
            return "mmcblk0: could not change (" + e + ")";
        }
    }

    static String prop(String key) {
        try {
            Class<?> sp = Class.forName("android.os.SystemProperties");
            return (String) sp.getMethod("get", String.class).invoke(null, key);
        } catch (Exception e) {
            return null;
        }
    }

    static void setProp(String key, String val) throws Exception {
        Class<?> sp = Class.forName("android.os.SystemProperties");
        sp.getMethod("set", String.class, String.class).invoke(null, key, val);
    }

    /**
     * The vendor framework launches persist.sys.power_package/power_class on a short power-key
     * press. The stock owner (com.htc.closedialog) is disabled, so the key did nothing. When on,
     * point it at our PowerActivity; when off, restore the vendor values. Only touches the
     * properties when they hold the vendor's or our own values.
     */
    static String applyPowerKey(boolean on) {
        try {
            String pkg = prop("persist.sys.power_package");
            boolean vendorOrEmpty = pkg == null || pkg.isEmpty() || VENDOR_POWER_PKG.equals(pkg);
            if (on && (vendorOrEmpty || POWER_PKG.equals(pkg))) {
                if (!POWER_PKG.equals(pkg)) {
                    setProp("persist.sys.power_package", POWER_PKG);
                    setProp("persist.sys.power_class", POWER_CLS);
                }
                return "Power key menu: on";
            }
            if (!on && POWER_PKG.equals(pkg)) {
                setProp("persist.sys.power_package", VENDOR_POWER_PKG);
                setProp("persist.sys.power_class", "com.htc.closedialog.WeiMiMainActivity");
            }
            return "Power key menu: " + (on ? "left alone (owner is " + pkg + ")" : "off");
        } catch (Exception e) {
            return "Power key menu: could not set (" + e + ")";
        }
    }

    /** Ask init to stop the vendor 'qw' superuser daemon (works because SELinux is permissive). */
    static String stopQw() {
        try {
            Class<?> sp = Class.forName("android.os.SystemProperties");
            Method set = sp.getMethod("set", String.class, String.class);
            Method get = sp.getMethod("get", String.class);
            set.invoke(null, "ctl.stop", "qw");
            Thread.sleep(300);
            return "qw root daemon: stop requested, state=" + get.invoke(null, "init.svc.qw");
        } catch (Exception e) {
            return "qw root daemon: could not stop (" + e + ")";
        }
    }
}

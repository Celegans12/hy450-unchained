package org.hy450.guard;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.provider.Settings;
import android.util.Log;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import java.util.List;

/**
 * Read-only security health check (Guard 2.0). Nothing here changes the device.
 * Indicators come from our own RE (re/vendor, re/framework, re/newfw) and the community
 * IoC lists (wiki/community-4pda.md). Lines starting with "!" are findings.
 */
final class Health {
    private Health() {}

    /** Vendor root / backdoor triggers: property -> value that means "armed". */
    static final String[][] PROPS = {
        {"hotack.adb.root", "1"},                 // adbd runs as root
        {"persist.vendor.dbgserver", "1"},        // root TCP debug server
        {"persist.sys.hotelserver_run", "1"},     // root copy of /sdcard files into /oem
        {"persist.sys.replace_start", "1"},       // root copy of USB files into /oem
        {"persist.sys.install_start", "1"},
        {"persist.sys.license_file", "1"},
        {"persist.sys.cp_oem_config", "1"},
    };
    /** Services that should be stopped. */
    static final String[] SERVICES = {"qw", "dbgserver"};
    /** Files that override vendor permission lists or run commands as root if planted. */
    static final String[] FILES = {
        "/oem/etc/init", "/oem/etc/grant_permission_apps.ini",
        "/oem/etc/allow_skip_permissions_review.ini", "/oem/etc/porvider_whitelist.ini",
        "/oem/etc/PermissionsReview_whitelist.ini", "/sdcard/runin_config", "/sdcard/preinstall",
        "/system/xbin/sysu",
    };
    /** Packages seen in malware families on sibling models (none present in our images). */
    static final String[] BAD_PKGS = {
        "com.hotack.silentsdk", "com.hotack.writesn", "com.me.cash5", "com.android.umanalytics.yiyou",
        "com.android.sysapp", "com.google.adtest", "com.fotas.wanapp", "com.htc.storeos",
    };
    /** Installers we accept for non-system apps (null = sideloaded by adb / pre-installed). */
    static final String[] OK_INSTALLERS = {"com.android.vending", "com.google.android.packageinstaller",
        "com.android.packageinstaller"};

    static String report(Context c) {
        StringBuilder r = new StringBuilder("Security health check (read-only)\n");
        int bad = 0;

        for (String[] p : PROPS) {
            String v = Guard.prop(p[0]);
            if (p[1].equals(v)) { r.append("! property ").append(p[0]).append('=').append(v).append(" (backdoor armed)\n"); bad++; }
        }
        for (String s : SERVICES) {
            String st = Guard.prop("init.svc." + s);
            if ("running".equals(st)) { r.append("! vendor service running: ").append(s).append('\n'); bad++; }
        }
        for (String f : FILES) {
            if (new File(f).exists()) { r.append("! override/backdoor file present: ").append(f).append('\n'); bad++; }
        }
        // /oem/customer.prop is the vendor's own file (always present) and init loads it as
        // system properties at boot: flag only root-ADB / backdoor-trigger lines in it.
        String cp = readAll("/oem/customer.prop");
        if (cp != null) {
            for (String line : cp.split("\n")) {
                String l = line.trim();
                if (l.matches("^(ro\\.debuggable|ro\\.secure|ro\\.adb\\.secure|service\\.adb\\.root"
                        + "|persist\\.sys\\.(hotelserver_run|replace_start|install_start))=.*")) {
                    r.append("! /oem/customer.prop sets ").append(l).append('\n'); bad++;
                }
            }
        }
        boolean oemRw = false;
        String mounts = readAll("/proc/mounts");
        if (mounts != null) for (String m : mounts.split("\n")) if (m.contains(" /oem vfat rw")) oemRw = true;
        r.append("/oem mount: ").append(oemRw ? "read-write (any app can plant boot files; enable oem_ro)" : "read-only").append('\n');

        PackageManager pm = c.getPackageManager();
        List<ApplicationInfo> apps = pm.getInstalledApplications(PackageManager.GET_UNINSTALLED_PACKAGES);
        for (ApplicationInfo ai : apps) {
            for (String b : BAD_PKGS) {
                if (b.equals(ai.packageName) && ai.enabled) {
                    r.append("! known-bad package installed and enabled: ").append(b).append('\n'); bad++;
                }
            }
            if ((ai.flags & ApplicationInfo.FLAG_SYSTEM) != 0) continue;
            String inst = null;
            try { inst = pm.getInstallerPackageName(ai.packageName); } catch (Exception ignored) {}
            if (inst != null && !isOk(inst)) {
                r.append("! app ").append(ai.packageName).append(" was installed by ").append(inst).append('\n'); bad++;
            }
        }

        String acc = Settings.Secure.getString(c.getContentResolver(), "enabled_accessibility_services");
        if (acc != null && acc.length() > 0) {
            for (String s : acc.split(":")) {
                if (s.isEmpty() || s.startsWith("com.android.nfx/")) continue;   // vendor Netflix D-pad helper
                r.append("! accessibility service enabled: ").append(s).append('\n'); bad++;
            }
        }

        r.append("GPU driver: ").append(gpuDriver()).append('\n');
        r.append(bad == 0 ? "No findings.\n" : bad + " finding(s).\n");
        Log.i(Guard.TAG, r.toString());
        return r.toString();
    }

    private static boolean isOk(String inst) {
        if (inst.startsWith("com.htc.") && !inst.equals("com.htc.storeos")) return true;
        for (String o : OK_INSTALLERS) if (o.equals(inst)) return true;
        return false;
    }

    /** "r20p0 (stock)" or the version string of our build, from /sys/module/mali_kbase. */
    static String gpuDriver() {
        String v = readLine("/sys/module/mali_kbase/version");
        String src = readLine("/sys/module/mali_kbase/srcversion");
        return (v != null ? v : "unknown version") + (src != null ? " src " + src : "");
    }

    static String readAll(String path) {
        StringBuilder sb = new StringBuilder();
        try (BufferedReader br = new BufferedReader(new FileReader(path))) {
            String l;
            while ((l = br.readLine()) != null) sb.append(l).append('\n');
            return sb.toString();
        } catch (Exception e) {
            return null;
        }
    }

    static String readLine(String path) {
        try (BufferedReader br = new BufferedReader(new FileReader(path))) {
            return br.readLine();
        } catch (Exception e) {
            return null;
        }
    }
}

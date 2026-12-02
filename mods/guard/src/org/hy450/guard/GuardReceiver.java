package org.hy450.guard;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.util.Log;

/** Re-applies protections at boot and when a blocked package is (re)installed or re-enabled. */
public class GuardReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context c, Intent i) {
        String action = i.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action) || Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)) {
            Guard.apply(c);
            AutoSwitchService.sync(c);
            return;
        }
        Uri data = i.getData();
        String pkg = data != null ? data.getSchemeSpecificPart() : null;
        if (pkg != null && Guard.isBlocked(pkg)) {
            StringBuilder r = new StringBuilder();
            Guard.disable(c.getPackageManager(), pkg, r);
            Log.i(Guard.TAG, action + " " + pkg + "\n" + r);
        }
    }
}

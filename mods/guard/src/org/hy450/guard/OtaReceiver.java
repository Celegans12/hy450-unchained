package org.hy450.guard;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/**
 * adb entry point. The sender must hold android.permission.DUMP (granted to the adb shell,
 * not to normal apps), so other apps cannot trigger an update:
 *   am broadcast -n org.hy450.guard/.OtaReceiver -a org.hy450.guard.APPLY_OTA --es zip /data/local/tmp/update.zip
 *   am broadcast -n org.hy450.guard/.OtaReceiver -a org.hy450.guard.CANCEL_OTA
 */
public class OtaReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context c, Intent i) {
        Intent s = new Intent(c, OtaService.class);
        if ("org.hy450.guard.CANCEL_OTA".equals(i.getAction())) s.putExtra("cancel", true);
        else s.putExtra("zip", i.getStringExtra("zip"));
        c.startService(s);
    }
}

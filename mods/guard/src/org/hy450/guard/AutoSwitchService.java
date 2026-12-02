package org.hy450.guard;

import android.app.ActivityManager;
import android.app.Service;
import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.Handler;
import android.os.IBinder;
import android.util.Log;

import java.util.List;

/**
 * HDMI auto-switch (opt-in): on TIF_HOTPLUG_CHANGE (sticky; device_id 1..3 = HDMI1..3, state != 0 =
 * plugged) switch to that HDMI input after a 3 s debounce, the way MagcubicOS does it (AwLiveTv
 * with extra input_source). On unplug of the input being shown, go back to the home screen.
 */
public class AutoSwitchService extends Service {
    static final String K_AUTO = "hdmi_auto";      // default false
    static final String LIVETV = "com.softwinner.awlivetv";
    private final Handler h = new Handler();
    private Runnable pending;

    private final BroadcastReceiver rx = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent i) {
            if (isInitialStickyBroadcast()) return;   // replayed old state, not a real plug
            final int id = i.getIntExtra("device_id", -1);
            final int state = i.getIntExtra("state", 0);
            Log.i(Guard.TAG, "HDMI hotplug device_id=" + id + " state=" + state);
            if (id < 1 || id > 3) return;
            if (pending != null) h.removeCallbacks(pending);
            pending = new Runnable() { public void run() { act(id, state); } };
            h.postDelayed(pending, 3000);
        }
    };

    private void act(int id, int state) {
        if (state != 0) {
            if (LIVETV.equals(topPackage())) return;          // already on a TV input
            Intent i = new Intent().setComponent(new ComponentName(LIVETV, LIVETV + ".MainActivity"));
            i.putExtra("input_source", "HDMI" + id);
            i.addFlags(0x8000 /* CLEAR_TASK */ | Intent.FLAG_ACTIVITY_NEW_TASK);
            try { startActivity(i); Log.i(Guard.TAG, "switched to HDMI" + id); }
            catch (Exception e) { Log.e(Guard.TAG, "switch failed", e); }
        } else if (LIVETV.equals(topPackage())) {
            Intent home = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(home);
            Log.i(Guard.TAG, "HDMI" + id + " unplugged: back to home");
        }
    }

    @SuppressWarnings("deprecation")
    private String topPackage() {
        try {
            List<ActivityManager.RunningTaskInfo> t =
                ((ActivityManager) getSystemService(ACTIVITY_SERVICE)).getRunningTasks(1);
            return t.isEmpty() ? null : t.get(0).topActivity.getPackageName();
        } catch (Exception e) { return null; }
    }

    static void sync(Context c) {
        Intent s = new Intent(c, AutoSwitchService.class);
        if (Guard.prefs(c).getBoolean(K_AUTO, false)) c.startService(s); else c.stopService(s);
    }

    @Override public void onCreate() {
        super.onCreate();
        registerReceiver(rx, new IntentFilter("android.intent.action.TIF_HOTPLUG_CHANGE"));
        Log.i(Guard.TAG, "HDMI auto-switch on");
    }

    @Override public void onDestroy() {
        unregisterReceiver(rx);
        if (pending != null) h.removeCallbacks(pending);
        Log.i(Guard.TAG, "HDMI auto-switch off");
        super.onDestroy();
    }

    @Override public int onStartCommand(Intent i, int f, int id) { return START_STICKY; }
    @Override public IBinder onBind(Intent i) { return null; }
}

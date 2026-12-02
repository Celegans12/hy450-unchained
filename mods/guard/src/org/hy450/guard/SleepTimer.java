package org.hy450.guard;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.PowerManager;
import android.os.SystemClock;
import android.util.Log;
import android.widget.Toast;

/**
 * Sleep timer: shuts down (not the vendor deep standby) after N minutes, with a warning 60 s
 * before. The deadline is kept in prefs (elapsed-realtime based, so a reboot clears it).
 */
public class SleepTimer extends BroadcastReceiver {
    static final String A_WARN = "org.hy450.guard.SLEEP_WARN", A_FIRE = "org.hy450.guard.SLEEP_FIRE";
    static final String K_AT = "sleep_at";

    static void set(Context c, int minutes) {
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        am.cancel(pi(c, A_WARN));
        am.cancel(pi(c, A_FIRE));
        if (minutes <= 0) { Guard.prefs(c).edit().remove(K_AT).commit(); return; }
        long at = SystemClock.elapsedRealtime() + minutes * 60000L;
        Guard.prefs(c).edit().putLong(K_AT, at).commit();
        am.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at - 60000L, pi(c, A_WARN));
        am.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pi(c, A_FIRE));
        Log.i(Guard.TAG, "sleep timer " + minutes + " min");
    }

    /** Minutes left, or 0 when no timer is set. */
    static long left(Context c) {
        long at = Guard.prefs(c).getLong(K_AT, 0);
        long ms = at - SystemClock.elapsedRealtime();
        return at == 0 || ms <= 0 ? 0 : (ms + 59999) / 60000;
    }

    private static PendingIntent pi(Context c, String action) {
        return PendingIntent.getBroadcast(c, 0, new Intent(action).setClass(c, SleepTimer.class),
            PendingIntent.FLAG_UPDATE_CURRENT);
    }

    @Override
    public void onReceive(Context c, Intent i) {
        if (left(c) == 0 && A_WARN.equals(i.getAction())) return;   // cancelled meanwhile
        if (A_WARN.equals(i.getAction())) {
            Toast.makeText(c, "Sleep timer: shutting down in 1 minute (open HY450 Guard to cancel)",
                Toast.LENGTH_LONG).show();
            return;
        }
        if (A_FIRE.equals(i.getAction()) && Guard.prefs(c).getLong(K_AT, 0) != 0) {
            Guard.prefs(c).edit().remove(K_AT).commit();
            Log.i(Guard.TAG, "sleep timer: shutting down");
            try {
                PowerManager pm = (PowerManager) c.getSystemService(Context.POWER_SERVICE);
                PowerManager.class.getMethod("shutdown", boolean.class, String.class, boolean.class)
                    .invoke(pm, false, "guard-sleep-timer", false);
            } catch (Exception e) {
                Log.e(Guard.TAG, "shutdown failed", e);
            }
        }
    }
}

package org.hy450.guard;

import android.app.Activity;
import android.content.Context;
import android.graphics.Color;
import android.os.Bundle;
import android.os.PowerManager;
import android.os.SystemClock;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.lang.reflect.Method;

/**
 * Power-key menu. The vendor framework starts persist.sys.power_package/power_class on a short
 * press of the power key; the stock owner (com.htc.closedialog) is disabled on this unit, so the
 * short press did nothing. Guard points those properties here (see Guard.applyPowerKey).
 */
public class PowerActivity extends Activity {
    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setPadding(64, 48, 64, 48);
        root.setBackgroundColor(Color.argb(230, 18, 18, 18));

        TextView t = new TextView(this);
        t.setText("Power");
        t.setTextSize(28);
        t.setTextColor(Color.WHITE);
        t.setGravity(Gravity.CENTER);
        root.addView(t);

        Button off = add(root, "Shut down");
        off.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { shutdown(); }
        });
        add(root, "Restart").setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { reboot(); }
        });
        // Not "sleep": on this firmware sleep is the vendor deep standby, which drops the
        // network within seconds and sometimes cold-boots (wiki/community-4pda.md).
        // Instead start the screensaver (dream): with persist.screenoff.enable=1 the vendor
        // PowerManagerService cuts the lamp+fan line (PrjScreen.set_led_power(3, 0)) and any
        // key restores it, the same path as the idle screensaver.
        boolean lampOff = "1".equals(Guard.prop("persist.screenoff.enable"));
        add(root, lampOff ? "Lamp off (any key wakes)" : "Screensaver (lamp stays on)")
            .setOnClickListener(new View.OnClickListener() {
                public void onClick(View v) { startDream(); }
            });
        add(root, "Cancel").setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { finish(); }
        });
        setContentView(root);
        off.requestFocus();
    }

    private Button add(LinearLayout root, String s) {
        Button bt = new Button(this);
        bt.setText(s);
        bt.setAllCaps(false);
        bt.setTextSize(20);
        root.addView(bt, new LinearLayout.LayoutParams(600, LinearLayout.LayoutParams.WRAP_CONTENT));
        return bt;
    }

    private PowerManager pm() {
        return (PowerManager) getSystemService(Context.POWER_SERVICE);
    }

    /** Hidden API PowerManager.shutdown(boolean confirm, String reason, boolean wait); needs REBOOT. */
    private void shutdown() {
        try {
            Method m = PowerManager.class.getMethod("shutdown", boolean.class, String.class, boolean.class);
            m.invoke(pm(), false, "guard-power-menu", false);
        } catch (Exception e) {
            Log.e(Guard.TAG, "shutdown failed", e);
        }
    }

    /** IDreamManager.dream() via the "dreams" service; needs WRITE_DREAM_STATE (system uid). */
    private void startDream() {
        finish();
        try {
            Object binder = Class.forName("android.os.ServiceManager")
                .getMethod("getService", String.class).invoke(null, "dreams");
            Object dm = Class.forName("android.service.dreams.IDreamManager$Stub")
                .getMethod("asInterface", android.os.IBinder.class).invoke(null, binder);
            dm.getClass().getMethod("dream").invoke(dm);
        } catch (Exception e) {
            Log.e(Guard.TAG, "dream failed", e);
        }
    }

    private void reboot() {
        try {
            pm().reboot(null);
        } catch (Exception e) {
            Log.e(Guard.TAG, "reboot failed", e);
        }
    }
}

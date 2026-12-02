package org.hy450.guard;

import android.app.Activity;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/** Remote-friendly status screen: protections, health check, switches. */
public class MainActivity extends Activity {
    private TextView status;
    private Button mmcBtn, qwBtn, powerBtn, hdmiBtn, sleepBtn;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(48, 32, 48, 32);
        root.setBackgroundColor(Color.rgb(18, 18, 18));

        TextView title = new TextView(this);
        title.setText("HY450 Guard");
        title.setTextSize(26);
        title.setTextColor(Color.WHITE);
        root.addView(title);

        Button apply = button("Apply protections now");
        apply.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { refresh(Guard.apply(MainActivity.this)); }
        });
        mmcBtn = button("");
        mmcBtn.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { toggle(Guard.K_MMC, true); }
        });
        qwBtn = button("");
        qwBtn.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { toggle(Guard.K_QW, false); }
        });
        powerBtn = button("");
        powerBtn.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { toggle(Guard.K_POWER, true); }
        });
        Button health = button("Run security health check");
        health.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { status.setText(Health.report(MainActivity.this)); }
        });
        Button keystone = button("Keystone (4 corners, profiles)");
        keystone.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { startActivity(new android.content.Intent(MainActivity.this, KeystoneActivity.class)); }
        });
        Button pic = button("Picture and sound (modes, lip-sync)");
        pic.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) { startActivity(new android.content.Intent(MainActivity.this, PictureSoundActivity.class)); }
        });
        hdmiBtn = button("");
        hdmiBtn.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                toggle(AutoSwitchService.K_AUTO, false);
                AutoSwitchService.sync(MainActivity.this);
            }
        });
        sleepBtn = button("");
        sleepBtn.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                // cycle: off -> 30 -> 60 -> 90 -> 120 -> off
                long left = SleepTimer.left(MainActivity.this);
                int next = left == 0 ? 30 : left <= 30 ? 60 : left <= 60 ? 90 : left <= 90 ? 120 : 0;
                SleepTimer.set(MainActivity.this, next);
                refreshButtons();
            }
        });
        root.addView(keystone);
        root.addView(pic);
        root.addView(sleepBtn);
        root.addView(hdmiBtn);
        root.addView(apply);
        root.addView(health);
        root.addView(mmcBtn);
        root.addView(qwBtn);
        root.addView(powerBtn);

        status = new TextView(this);
        status.setTextColor(Color.LTGRAY);
        status.setTextSize(16);
        ScrollView sv = new ScrollView(this);
        sv.addView(status);
        root.addView(sv);
        setContentView(root);

        refresh(Guard.apply(this));
        apply.requestFocus();
    }

    private Button button(String text) {
        Button bt = new Button(this);
        bt.setText(text);
        bt.setAllCaps(false);
        return bt;
    }

    private void toggle(String key, boolean def) {
        SharedPreferences p = Guard.prefs(this);
        p.edit().putBoolean(key, !p.getBoolean(key, def)).commit();
        refresh(Guard.apply(this));
    }

    private void refresh(String report) {
        SharedPreferences p = Guard.prefs(this);
        mmcBtn.setText("Tighten storage device permissions: " + (p.getBoolean(Guard.K_MMC, true) ? "ON" : "OFF"));
        qwBtn.setText("Stop vendor 'qw' root daemon: " + (p.getBoolean(Guard.K_QW, false) ? "ON" : "OFF"));
        powerBtn.setText("Power key opens Guard power menu: " + (p.getBoolean(Guard.K_POWER, true) ? "ON" : "OFF"));
        refreshButtons();
        status.setText(report + "\n" + Health.report(this));
    }

    private void refreshButtons() {
        SharedPreferences p = Guard.prefs(this);
        hdmiBtn.setText("Switch to HDMI when a source is plugged in: " + (p.getBoolean(AutoSwitchService.K_AUTO, false) ? "ON" : "OFF"));
        long left = SleepTimer.left(this);
        sleepBtn.setText("Sleep timer (shut down): " + (left == 0 ? "OFF" : left + " min left") + "   [press to change]");
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (sleepBtn != null) refreshButtons();
    }
}

/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

/**
 * "Projection" panel (TV style, on the right over whatever is on screen): the four mounting modes and a
 * link to the keystone screen. Up/down choose, OK applies, Back closes.
 *
 * A new mode applies at once and must be kept with OK within 15 s, otherwise the previous one comes back -
 * so a wrong choice (picture upside down on a table) undoes itself without the user having to find the
 * right row in a turned picture.
 *
 * Opened from Settings -> Device Preferences -> Projection (TvSettings patch 0057), from the launcher's
 * settings row, or with {@code am start -a org.hy450.keystone.PROJECTION}.
 */
public class ProjectionActivity extends Activity {
    private static final int CONFIRM_SECONDS = 15;
    private static final int ROW_KEYSTONE = Projection.IDS.length;

    private final Handler mHandler = new Handler(Looper.getMainLooper());
    private final List<View> mRowViews = new ArrayList<>();
    private LinearLayout mList;
    private TextView mStatus;
    private int mSelected;
    private int mActive;
    /** Mode to return to if the new one is not confirmed, or -1. */
    private int mRevertTo = -1;
    private int mCountdown;

    private final Runnable mTick = new Runnable() {
        @Override
        public void run() {
            if (mRevertTo < 0) return;
            if (--mCountdown <= 0) {
                int back = mRevertTo;
                mRevertTo = -1;
                apply(back);
                mStatus.setText("Not confirmed: back to " + Projection.LABELS[back]);
                rebuild();
                return;
            }
            mStatus.setText("Press OK to keep this setting (" + mCountdown + " s)");
            mHandler.postDelayed(this, 1000);
        }
    };

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        mActive = Projection.current();
        mSelected = mActive;

        FrameLayout root = new FrameLayout(this);
        LinearLayout panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(0xE0181A1F);
        bg.setCornerRadius(dp(12));
        panel.setBackground(bg);
        panel.setPadding(dp(20), dp(16), dp(20), dp(16));
        panel.addView(text("Projection", 22, Color.WHITE));
        TextView hint = text("Up/down: choose   OK: apply   Back: close", 12, 0xFF9AA0A6);
        hint.setPadding(0, dp(2), 0, dp(10));
        panel.addView(hint);
        mList = new LinearLayout(this);
        mList.setOrientation(LinearLayout.VERTICAL);
        panel.addView(mList);
        mStatus = text("", 14, 0xFFFDD663);
        mStatus.setPadding(dp(12), dp(12), dp(12), 0);
        panel.addView(mStatus);
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(dp(420), -2, Gravity.END | Gravity.CENTER_VERTICAL);
        lp.setMargins(dp(16), dp(16), dp(16), dp(16));
        root.addView(panel, lp);
        setContentView(root);
        rebuild();
    }

    @Override
    protected void onPause() {
        super.onPause();
        // Leaving while a change waits for OK counts as "not confirmed".
        if (mRevertTo >= 0) {
            int back = mRevertTo;
            mRevertTo = -1;
            mHandler.removeCallbacks(mTick);
            apply(back);
        }
    }

    private void rebuild() {
        mList.removeAllViews();
        mRowViews.clear();
        for (int r = 0; r <= ROW_KEYSTONE; r++) {
            View row = makeRow(r);
            mList.addView(row);
            mRowViews.add(row);
        }
        highlight();
    }

    private View makeRow(int r) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(8), dp(12), dp(8));
        if (r == ROW_KEYSTONE) {
            box.addView(text("Keystone correction  ›", 16, Color.WHITE));
            box.addView(text("Straighten the picture's edges (manual corners, auto keystone)", 12, 0xFF9AA0A6));
            return box;
        }
        String mark = r == mActive ? "●  " : "○  ";
        box.addView(text(mark + Projection.LABELS[r], 16, r == mActive ? 0xFF8AB4F8 : Color.WHITE));
        TextView h = text(Projection.HINTS[r], 12, 0xFF9AA0A6);
        h.setPadding(dp(26), 0, 0, 0);
        box.addView(h);
        return box;
    }

    private void highlight() {
        for (int r = 0; r < mRowViews.size(); r++) {
            View row = mRowViews.get(r);
            if (r == mSelected) {
                GradientDrawable d = new GradientDrawable();
                d.setColor(0x33FFFFFF);
                d.setCornerRadius(dp(8));
                row.setBackground(d);
            } else {
                row.setBackground(null);
            }
        }
    }

    @Override
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        switch (keyCode) {
            case KeyEvent.KEYCODE_DPAD_UP:
                if (mSelected > 0) mSelected--;
                highlight();
                return true;
            case KeyEvent.KEYCODE_DPAD_DOWN:
                if (mSelected < ROW_KEYSTONE) mSelected++;
                highlight();
                return true;
            case KeyEvent.KEYCODE_DPAD_CENTER:
            case KeyEvent.KEYCODE_ENTER:
            case KeyEvent.KEYCODE_NUMPAD_ENTER:
                if (event.getRepeatCount() == 0) ok();
                return true;
        }
        return super.onKeyDown(keyCode, event);
    }

    private void ok() {
        if (mRevertTo >= 0) {
            // Any OK while the countdown runs keeps the new mode.
            mRevertTo = -1;
            mHandler.removeCallbacks(mTick);
            mStatus.setText("Saved: " + Projection.LABELS[mActive]);
            return;
        }
        if (mSelected == ROW_KEYSTONE) {
            startActivity(new Intent(this, KeystoneActivity.class));
            return;
        }
        if (mSelected == mActive) return;
        int from = mActive;
        apply(mSelected);
        mRevertTo = from;
        mCountdown = CONFIRM_SECONDS;
        mStatus.setText("Press OK to keep this setting (" + mCountdown + " s)");
        mHandler.removeCallbacks(mTick);
        mHandler.postDelayed(mTick, 1000);
        rebuild();
    }

    private void apply(int mode) {
        Projection.set(mActive, mode, (KeystoneApp) getApplication());
        mActive = mode;
        mSelected = mode;
    }

    private TextView text(String s, int sp, int color) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
        t.setTextColor(color);
        return t;
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }
}

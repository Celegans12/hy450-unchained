/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.app.Activity;
import android.os.Bundle;
import android.os.SystemProperties;
import android.view.KeyEvent;

import java.util.Locale;

/**
 * Remote-driven keystone screen (TV style, every key on the HY450 remote):
 *   OK        next mode: Trapezoid -> top-left -> top-right -> bottom-right -> bottom-left
 *   OK (hold) reset the manual corners
 *   arrows    Trapezoid: UP narrows the top, DOWN the bottom, LEFT shortens the left edge,
 *             RIGHT the right edge (pressing the opposite way first undoes the other side).
 *             Corner modes: move the highlighted corner the way the arrow points.
 *   MENU      auto keystone on/off;  MENU (hold) calibrate level (projector standing level)
 *   BACK      save and leave
 * Steps: 1/1000 per press, 4/1000 while held, 8/1000 after ~1 s held (stock: 1 -> 8).
 */
public class KeystoneActivity extends Activity {
    private static final String[] MODES = {
        "Trapezoid", "Top-left corner", "Top-right corner", "Bottom-right corner", "Bottom-left corner"
    };

    private PatternView mView;
    private KeystoneApp mApp;
    private float[] mManual;
    private int mMode;
    private String mNote = "";

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        mApp = (KeystoneApp) getApplication();
        mView = new PatternView(this);
        setContentView(mView);
    }

    @Override
    protected void onResume() {
        super.onResume();
        mManual = Keystone.loadManual();
        if (Keystone.current() == null) {
            mNote = "SurfaceFlinger has no keystone support (patches 0020/0021)";
        }
        push();
    }

    @Override
    protected void onPause() {
        super.onPause();
        Keystone.saveManual(mManual);
    }

    @Override
    public boolean onKeyDown(int keyCode, KeyEvent e) {
        switch (keyCode) {
            case KeyEvent.KEYCODE_DPAD_CENTER:
            case KeyEvent.KEYCODE_ENTER:
            case KeyEvent.KEYCODE_MENU:
                if (e.getRepeatCount() == 0) e.startTracking();
                return true;
            case KeyEvent.KEYCODE_DPAD_UP:
            case KeyEvent.KEYCODE_DPAD_DOWN:
            case KeyEvent.KEYCODE_DPAD_LEFT:
            case KeyEvent.KEYCODE_DPAD_RIGHT:
                adjust(keyCode, step(e.getRepeatCount()));
                return true;
        }
        return super.onKeyDown(keyCode, e);
    }

    @Override
    public boolean onKeyLongPress(int keyCode, KeyEvent e) {
        if (keyCode == KeyEvent.KEYCODE_DPAD_CENTER || keyCode == KeyEvent.KEYCODE_ENTER) {
            mManual = new float[8];
            mMode = 0;
            mNote = "Manual corners reset";
            push();
            return true;
        }
        if (keyCode == KeyEvent.KEYCODE_MENU) {
            calibrateLevel();
            return true;
        }
        return super.onKeyLongPress(keyCode, e);
    }

    @Override
    public boolean onKeyUp(int keyCode, KeyEvent e) {
        if (e.isTracking() && !e.isCanceled()) {
            if (keyCode == KeyEvent.KEYCODE_DPAD_CENTER || keyCode == KeyEvent.KEYCODE_ENTER) {
                mMode = (mMode + 1) % MODES.length;
                mNote = "";
                push();
                return true;
            }
            if (keyCode == KeyEvent.KEYCODE_MENU) {
                toggleAuto();
                return true;
            }
        }
        return super.onKeyUp(keyCode, e);
    }

    private static float step(int repeat) {
        if (repeat == 0) return 0.001f;
        return repeat < 10 ? 0.004f : 0.008f;
    }

    private void adjust(int key, float s) {
        final float[] v = mManual;
        final boolean up = key == KeyEvent.KEYCODE_DPAD_UP, down = key == KeyEvent.KEYCODE_DPAD_DOWN;
        final boolean left = key == KeyEvent.KEYCODE_DPAD_LEFT, right = key == KeyEvent.KEYCODE_DPAD_RIGHT;
        switch (mMode) {
            case 0: // trapezoid
                if (up) pair(v, Keystone.LTX, Keystone.RTX, Keystone.LBX, Keystone.RBX, s);
                if (down) pair(v, Keystone.LBX, Keystone.RBX, Keystone.LTX, Keystone.RTX, s);
                if (left) pair(v, Keystone.LTY, Keystone.LBY, Keystone.RTY, Keystone.RBY, s);
                if (right) pair(v, Keystone.RTY, Keystone.RBY, Keystone.LTY, Keystone.LBY, s);
                break;
            case 1: // top-left: right/down move it in
                move(v, Keystone.LTX, right, left, s);
                move(v, Keystone.LTY, down, up, s);
                break;
            case 2: // top-right: left/down move it in
                move(v, Keystone.RTX, left, right, s);
                move(v, Keystone.RTY, down, up, s);
                break;
            case 3: // bottom-right: left/up move it in
                move(v, Keystone.RBX, left, right, s);
                move(v, Keystone.RBY, up, down, s);
                break;
            case 4: // bottom-left: right/up move it in
                move(v, Keystone.LBX, right, left, s);
                move(v, Keystone.LBY, up, down, s);
                break;
        }
        Keystone.clamp(v);
        mNote = "";
        push();
    }

    /** Narrow the edge (a, b); if the opposite edge (oa, ob) is narrowed, undo that first. */
    private static void pair(float[] v, int a, int b, int oa, int ob, float s) {
        if (v[oa] > 0 || v[ob] > 0) {
            v[oa] = Math.max(0, v[oa] - s);
            v[ob] = Math.max(0, v[ob] - s);
        } else {
            v[a] += s;
            v[b] += s;
        }
    }

    private static void move(float[] v, int i, boolean in, boolean out, float s) {
        if (in) v[i] += s;
        if (out) v[i] = Math.max(0, v[i] - s);
    }

    private void toggleAuto() {
        boolean on = !Keystone.autoEnabled();
        if (on && !mApp.auto().available()) {
            mNote = "No accelerometer found (iio stk8ba*)";
        } else {
            mApp.setAuto(on);
            mNote = on ? "Auto keystone on" : "Auto keystone off";
        }
        push();
    }

    private void calibrateLevel() {
        AutoKeystone a = mApp.auto();
        if (!Keystone.autoEnabled() || Double.isNaN(a.rawPitch())) {
            mNote = "Turn auto keystone on first (MENU), then hold MENU";
        } else {
            SystemProperties.set(Keystone.PROP_ZERO, String.format(Locale.ROOT, "%.2f", a.rawPitch()));
            a.poke();
            mNote = String.format(Locale.ROOT, "Level set (zero %.2f deg)", a.rawPitch());
        }
        push();
    }

    /** Sends auto + manual to SurfaceFlinger and redraws the help. */
    private void push() {
        float[] total = Keystone.sum(mApp.auto().autoInsets(), mManual);
        Keystone.apply(total);
        final int corner = mMode == 0 ? -1 : mMode - 1;
        final float[] v = mManual;
        String auto = Keystone.autoEnabled()
                ? String.format(Locale.ROOT, "Auto: on, pitch %.1f deg", mApp.auto().pitch())
                : "Auto: off";
        mView.setState(corner,
                "Keystone - " + MODES[mMode] + "   (" + auto + ")",
                String.format(Locale.ROOT, "LT %d,%d  RT %d,%d  RB %d,%d  LB %d,%d  (1/1000)",
                        r(v[Keystone.LTX]), r(v[Keystone.LTY]), r(v[Keystone.RTX]), r(v[Keystone.RTY]),
                        r(v[Keystone.RBX]), r(v[Keystone.RBY]), r(v[Keystone.LBX]), r(v[Keystone.LBY])),
                "OK: next mode (hold: reset)   Arrows: adjust",
                "MENU: auto on/off (hold: calibrate level)   BACK: save",
                mNote);
    }

    private static int r(float f) {
        return Math.round(f * 1000);
    }
}

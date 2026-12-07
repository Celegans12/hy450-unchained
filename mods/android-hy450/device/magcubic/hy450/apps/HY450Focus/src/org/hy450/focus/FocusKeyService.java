package org.hy450.focus;

import android.accessibilityservice.AccessibilityService;
import android.util.Log;
import android.view.KeyEvent;
import android.view.accessibility.AccessibilityEvent;
import android.widget.Toast;

import java.io.FileOutputStream;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Focus keys -> lens motor. hy310-focus-motor's motor_ctrl takes (cmd << 8) | (steps & 0x7f): cmd 8 = up and
 * 9 = down with the manual (stock remote) timing; the write blocks while the motor runs, so it happens on one
 * background thread, and at most two moves wait (holding the key does not pile up minutes of motor travel).
 */
public class FocusKeyService extends AccessibilityService {
    private static final String TAG = "HY450Focus";
    private static final String MOTOR = "/sys/devices/platform/motor-ctr/motor_ctrl";
    private static final int CMD_UP = 8, CMD_DOWN = 9;
    private static final int STEPS_PRESS = 6;   // one short press
    private static final int STEPS_REPEAT = 12; // each auto-repeat while the key is held
    private static final int MAX_QUEUED = 2;

    private final ExecutorService mMotor = Executors.newSingleThreadExecutor();
    private final AtomicInteger mQueued = new AtomicInteger();
    private Toast mToast;

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        int code = event.getKeyCode();
        if (code != KeyEvent.KEYCODE_F4 && code != KeyEvent.KEYCODE_F5) return false;
        if (event.getAction() == KeyEvent.ACTION_DOWN) {
            boolean up = code == KeyEvent.KEYCODE_F4;
            move(up ? CMD_UP : CMD_DOWN, event.getRepeatCount() == 0 ? STEPS_PRESS : STEPS_REPEAT);
            if (event.getRepeatCount() == 0) show(up ? R.string.focus_up : R.string.focus_down);
        }
        return true; // consumed: the focus keys never reach the app in front
    }

    private void move(final int cmd, final int steps) {
        if (mQueued.get() >= MAX_QUEUED) return;
        mQueued.incrementAndGet();
        mMotor.execute(new Runnable() {
            @Override
            public void run() {
                try (FileOutputStream out = new FileOutputStream(MOTOR)) {
                    out.write(Integer.toString((cmd << 8) | (steps & 0x7f)).getBytes());
                } catch (Exception e) {
                    Log.w(TAG, "motor write failed: " + e);
                } finally {
                    mQueued.decrementAndGet();
                }
            }
        });
    }

    private void show(int text) {
        if (mToast != null) mToast.cancel();
        mToast = Toast.makeText(this, text, Toast.LENGTH_SHORT);
        mToast.show();
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {}

    @Override
    public void onInterrupt() {}

    @Override
    public void onDestroy() {
        mMotor.shutdownNow();
        super.onDestroy();
    }
}

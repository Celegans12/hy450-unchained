package org.hy450.picture;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

/**
 * TV-style picture panel: a column on the right over whatever is on the panel (the activity is translucent, so the
 * picture - the launcher, a video, the live HDMI input - stays visible and every change shows at once).
 * D-pad up/down picks a row, left/right changes it (held keys speed up), OK on "Reset" restores the mode's preset,
 * BACK closes and saves.
 *
 * Started from the launcher's settings row, from HY450Hdmi with MENU, or by
 * {@code am start -a org.hy450.picture.PICTURE_SETTINGS [--es source hdmi]}.
 */
public class PictureActivity extends Activity {
    private static final int ROW_SOURCE = -1, ROW_ENABLE = -2, ROW_MODE = -3, ROW_RESET = -4;

    private PictureStore mStore;
    private String mSource;
    private final List<Integer> mRows = new ArrayList<>();
    private final List<View> mRowViews = new ArrayList<>();
    private int mSelected;
    private LinearLayout mList;
    private ScrollView mScroll;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        mStore = new PictureStore(this);
        String extra = getIntent().getStringExtra("source");
        mSource = PictureModel.SOURCE_HDMI.equals(extra) || PictureModel.SOURCE_UI.equals(extra) ? extra
                : PictureStore.shownSource();

        FrameLayout root = new FrameLayout(this);
        LinearLayout panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(0xE0181A1F);
        bg.setCornerRadius(dp(12));
        panel.setBackground(bg);
        panel.setPadding(dp(20), dp(16), dp(20), dp(16));
        TextView title = text("Picture", 22, Color.WHITE);
        panel.addView(title);
        TextView hint = text("Up/down: choose   Left/right: change   Back: close", 12, 0xFF9AA0A6);
        hint.setPadding(0, dp(2), 0, dp(10));
        panel.addView(hint);
        mScroll = new ScrollView(this);
        mList = new LinearLayout(this);
        mList.setOrientation(LinearLayout.VERTICAL);
        mScroll.addView(mList);
        panel.addView(mScroll, new LinearLayout.LayoutParams(-1, 0, 1));
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(dp(400), -1, Gravity.END);
        lp.setMargins(dp(16), dp(16), dp(16), dp(16));
        root.addView(panel, lp);
        setContentView(root);
        rebuild();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        String extra = intent.getStringExtra("source");
        if (PictureModel.SOURCE_HDMI.equals(extra) || PictureModel.SOURCE_UI.equals(extra)) {
            mSource = extra;
            rebuild();
        }
    }

    @Override
    protected void onPause() {
        super.onPause();
        mStore.persistNow();
    }

    // ---- rows ----

    private void rebuild() {
        String mode = mStore.mode(mSource);
        int[] v = mStore.values(mSource, mode);
        boolean hdmi = PictureModel.SOURCE_HDMI.equals(mSource);
        mRows.clear();
        mRows.add(ROW_SOURCE);
        mRows.add(ROW_ENABLE);
        mRows.add(ROW_MODE);
        int[] order = {PictureModel.BRIGHTNESS, PictureModel.CONTRAST, PictureModel.SATURATION, PictureModel.HUE,
                PictureModel.SHARPNESS, PictureModel.GAMMA, PictureModel.COLOUR_TEMP};
        for (int i : order) if (hdmi || !PictureModel.HDMI_ONLY[i]) mRows.add(i);
        if (v[PictureModel.COLOUR_TEMP] == PictureModel.CT_USER) {
            for (int i = PictureModel.R_GAIN; i <= PictureModel.B_OFFSET; i++) mRows.add(i);
        }
        if (hdmi) {
            mRows.add(PictureModel.TNR);
            mRows.add(PictureModel.SNR);
            mRows.add(PictureModel.DCI);
            mRows.add(PictureModel.BLACK_EXT);
        }
        mRows.add(ROW_RESET);
        if (mSelected >= mRows.size()) mSelected = mRows.size() - 1;

        mList.removeAllViews();
        mRowViews.clear();
        for (int r = 0; r < mRows.size(); r++) {
            View row = makeRow(mRows.get(r), mode, v);
            mList.addView(row);
            mRowViews.add(row);
        }
        highlight();
    }

    private View makeRow(int row, String mode, int[] v) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(8), dp(12), dp(8));
        LinearLayout line = new LinearLayout(this);
        line.setOrientation(LinearLayout.HORIZONTAL);
        String label;
        String value;
        switch (row) {
            case ROW_SOURCE:
                label = "Settings for";
                value = PictureModel.SOURCE_HDMI.equals(mSource) ? "HDMI input" : "Android";
                if (mSource.equals(PictureStore.shownSource())) value += " (on screen)";
                break;
            case ROW_ENABLE:
                label = "Picture processing";
                value = mStore.enabled() ? "On" : "Off";
                break;
            case ROW_MODE:
                label = "Picture mode";
                value = PictureModel.modeNames(mSource)[indexOf(PictureModel.modes(mSource), mode)];
                break;
            case ROW_RESET:
                label = "Reset this mode";
                value = "OK";
                break;
            default:
                label = PictureModel.LABELS[row];
                value = PictureModel.format(row, v[row]);
                break;
        }
        TextView l = text(label, 16, Color.WHITE);
        line.addView(l, new LinearLayout.LayoutParams(0, -2, 1));
        TextView val = text(row == ROW_RESET ? value : "‹ " + value + " ›", 16, 0xFF8AB4F8);
        line.addView(val);
        box.addView(line);
        if (row >= 0 && PictureModel.isSlider(row)) {
            ProgressBar bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
            bar.setMax(PictureModel.MAX[row] - PictureModel.MIN[row]);
            bar.setProgress(v[row] - PictureModel.MIN[row]);
            box.addView(bar, new LinearLayout.LayoutParams(-1, dp(6)));
        }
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
        final View sel = mRowViews.get(mSelected);
        mScroll.post(() -> mScroll.requestChildRectangleOnScreen(sel,
                new android.graphics.Rect(0, 0, sel.getWidth(), sel.getHeight()), false));
    }

    // ---- keys ----

    @Override
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        switch (keyCode) {
            case KeyEvent.KEYCODE_DPAD_UP:
                if (mSelected > 0) mSelected--;
                highlight();
                return true;
            case KeyEvent.KEYCODE_DPAD_DOWN:
                if (mSelected < mRows.size() - 1) mSelected++;
                highlight();
                return true;
            case KeyEvent.KEYCODE_DPAD_LEFT:
                change(-1, event.getRepeatCount());
                return true;
            case KeyEvent.KEYCODE_DPAD_RIGHT:
                change(1, event.getRepeatCount());
                return true;
            case KeyEvent.KEYCODE_DPAD_CENTER:
            case KeyEvent.KEYCODE_ENTER:
                if (mRows.get(mSelected) == ROW_RESET) {
                    mStore.resetMode(mSource, mStore.mode(mSource));
                    rebuild();
                } else {
                    change(1, 0);
                }
                return true;
            case KeyEvent.KEYCODE_MENU:
                finish();
                return true;
            default:
                return super.onKeyDown(keyCode, event);
        }
    }

    private void change(int dir, int repeat) {
        int row = mRows.get(mSelected);
        String mode = mStore.mode(mSource);
        switch (row) {
            case ROW_SOURCE:
                mSource = PictureModel.SOURCE_HDMI.equals(mSource) ? PictureModel.SOURCE_UI
                        : PictureModel.SOURCE_HDMI;
                break;
            case ROW_ENABLE:
                mStore.setEnabled(!mStore.enabled());
                break;
            case ROW_MODE: {
                String[] modes = PictureModel.modes(mSource);
                int i = (indexOf(modes, mode) + dir + modes.length) % modes.length;
                mStore.setMode(mSource, modes[i]);
                break;
            }
            case ROW_RESET:
                return;
            default: {
                int[] v = mStore.values(mSource, mode);
                int step = PictureModel.STEP[row];
                if (PictureModel.isSlider(row) && repeat > 4) step *= PictureModel.MAX[row] > 100 ? 8 : 3;
                int nv;
                if (PictureModel.isSlider(row)) {
                    nv = PictureModel.clamp(row, v[row] + dir * step);
                } else {   // lists wrap around
                    int n = PictureModel.MAX[row] - PictureModel.MIN[row] + 1;
                    nv = PictureModel.MIN[row] + ((v[row] - PictureModel.MIN[row] + dir) % n + n) % n;
                }
                if (nv == v[row]) return;
                mStore.setValue(mSource, mode, row, nv);
                break;
            }
        }
        rebuild();
    }

    // ---- helpers ----

    private static int indexOf(String[] a, String s) {
        for (int i = 0; i < a.length; i++) if (a[i].equals(s)) return i;
        return 0;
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

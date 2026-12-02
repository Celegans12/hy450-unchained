package org.hy450.guard;

import android.app.Activity;
import android.content.Context;
import android.media.AudioManager;
import android.os.Bundle;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;

/** Picture mode + basic picture controls (tvserver) and lip-sync speaker delay (audio HAL). */
public class PictureSoundActivity extends Activity {
    private TextView mode, status, delay;
    private final int[] types = {TvServer.BRIGHTNESS, TvServer.CONTRAST, TvServer.SATURATION, TvServer.SHARPNESS};
    private final String[] names = {"Brightness", "Contrast", "Saturation", "Sharpness"};
    private final TextView[] vals = new TextView[4];
    private TextView temp;
    private static final String[] TEMPS = {"Standard", "Cool", "Warm"};

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        LinearLayout root = Ui.page(this, "Picture and sound");
        mode = Ui.text(this, root, "");
        LinearLayout modes = Ui.hrow(this, root);
        ArrayList<String> list = TvServer.modes();
        for (final String m : list) {
            Ui.button(this, modes, m, new View.OnClickListener() { public void onClick(View x) {
                show(TvServer.setMode(m) ? "Mode: " + m : "Could not set mode"); refresh(); } });
        }
        if (list.isEmpty()) Ui.text(this, root, "(picture service not reachable)");
        for (int i = 0; i < 4; i++) {
            final int t = types[i];
            vals[i] = Ui.stepper(this, root, names[i], new Ui.Step() { public void step(int dir) {
                int cur = TvServer.getPQ(t);
                if (cur < 0) { show("Could not read"); return; }
                TvServer.setPQ(t, Math.max(0, Math.min(100, cur + dir * 2))); refresh(); } });
        }
        temp = Ui.stepper(this, root, "Colour temperature", new Ui.Step() { public void step(int dir) {
            int cur = Math.max(0, TvServer.getPQ(TvServer.COLOR_TEMP));
            TvServer.setPQ(TvServer.COLOR_TEMP, (cur + 3 + dir) % 3); refresh(); } });
        Ui.text(this, root, " ");
        Ui.text(this, root, "Lip-sync: delays the projector speaker so sound matches the picture (0-500 ms). Saved per input (apps, HDMI 1/2).");
        delay = Ui.stepper(this, root, "Speaker delay (ms)", new Ui.Step() { public void step(int dir) {
            int d = Math.max(0, Math.min(500, getDelay() + dir * 10));
            am().setParameters("spk_delay=" + d); refresh(); } });
        status = Ui.text(this, root, "");
        refresh();
    }

    private AudioManager am() { return (AudioManager) getSystemService(Context.AUDIO_SERVICE); }

    private int getDelay() {
        String s = am().getParameters("spk_delay");
        try { return Integer.parseInt(s.substring(s.indexOf('=') + 1).trim()); } catch (Exception e) { return 0; }
    }

    private void refresh() {
        String m = TvServer.getMode();
        mode.setText("Current picture mode: " + (m == null ? "?" : m));
        for (int i = 0; i < 4; i++) vals[i].setText(String.valueOf(TvServer.getPQ(types[i])));
        int t = TvServer.getPQ(TvServer.COLOR_TEMP);
        temp.setText(t >= 0 && t < 3 ? TEMPS[t] : "?");
        delay.setText(String.valueOf(getDelay()));
    }

    private void show(String s) { status.setText(s); }
}

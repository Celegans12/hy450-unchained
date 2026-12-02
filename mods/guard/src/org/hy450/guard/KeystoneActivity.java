package org.hy450.guard;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

/** Four-corner keystone with 3 profiles. Changes apply live; SurfaceFlinger persists them. */
public class KeystoneActivity extends Activity {
    static final int STEP = 5;   // thousandths of the panel per press
    private int[] v;
    private final TextView[] vals = new TextView[8];
    private TextView status;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        v = Keystone.current();
        LinearLayout root = Ui.page(this, "Keystone (4 corners)");
        Ui.text(this, root, "Each value moves that corner inward, in thousandths of the picture. Changes apply at once and survive a restart.");
        for (int i = 0; i < 8; i++) {
            final int idx = i;
            vals[i] = Ui.stepper(this, root, Keystone.LABELS[i], new Ui.Step() {
                public void step(int dir) { change(idx, dir * STEP); }
            });
        }
        LinearLayout prof = Ui.hrow(this, root);
        for (int s = 1; s <= 3; s++) {
            final int slot = s;
            Ui.button(this, prof, "Save " + s, new View.OnClickListener() { public void onClick(View x) {
                Keystone.saveProfile(KeystoneActivity.this, slot, v); show("Saved to profile " + slot); } });
            Ui.button(this, prof, "Load " + s, new View.OnClickListener() { public void onClick(View x) {
                int[] p = Keystone.loadProfile(KeystoneActivity.this, slot);
                if (p == null) { show("Profile " + slot + " is empty"); return; }
                if (Keystone.apply(p)) { v = p; refresh(); show("Loaded profile " + slot); } } });
        }
        Ui.button(this, root, "Reset (no correction)", new View.OnClickListener() { public void onClick(View x) {
            int[] z = new int[8];
            if (Keystone.apply(z)) { v = z; refresh(); show("Reset"); } } });
        status = Ui.text(this, root, "");
        refresh();
    }

    private void change(int i, int delta) {
        int[] n = v.clone();
        n[i] = Math.max(0, Math.min(Keystone.MAX, n[i] + delta));
        if (!Keystone.valid(n)) { show("Limit reached (opposite corners together max " + Keystone.MAX + ")"); return; }
        if (Keystone.apply(n)) { v = n; refresh(); show(""); } else show("Could not apply");
    }

    private void refresh() { for (int i = 0; i < 8; i++) vals[i].setText(String.valueOf(v[i])); }

    private void show(String s) { status.setText(s); }
}

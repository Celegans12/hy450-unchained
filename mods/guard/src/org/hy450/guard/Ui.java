package org.hy450.guard;

import android.app.Activity;
import android.graphics.Color;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/** Remote-friendly building blocks: titles, buttons and "label  value  [-] [+]" rows. */
final class Ui {
    interface Step { void step(int dir); }

    private Ui() {}

    static LinearLayout page(Activity a, String title) {
        LinearLayout root = new LinearLayout(a);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(48, 24, 48, 24);
        root.setBackgroundColor(Color.rgb(18, 18, 18));
        TextView t = new TextView(a);
        t.setText(title);
        t.setTextSize(24);
        t.setTextColor(Color.WHITE);
        root.addView(t);
        ScrollView sv = new ScrollView(a);
        sv.addView(root);
        a.setContentView(sv);
        return root;
    }

    static TextView text(Activity a, LinearLayout parent, String s) {
        TextView t = new TextView(a);
        t.setText(s);
        t.setTextColor(Color.LTGRAY);
        t.setTextSize(15);
        parent.addView(t);
        return t;
    }

    static Button button(Activity a, LinearLayout parent, String s, View.OnClickListener l) {
        Button b = new Button(a);
        b.setText(s);
        b.setAllCaps(false);
        b.setOnClickListener(l);
        parent.addView(b);
        return b;
    }

    static LinearLayout hrow(Activity a, LinearLayout parent) {
        LinearLayout r = new LinearLayout(a);
        r.setOrientation(LinearLayout.HORIZONTAL);
        r.setGravity(Gravity.CENTER_VERTICAL);
        parent.addView(r);
        return r;
    }

    /** Adds a row and returns the value TextView so the caller can refresh it. */
    static TextView stepper(Activity a, LinearLayout parent, String label, final Step s) {
        LinearLayout r = hrow(a, parent);
        TextView l = new TextView(a);
        l.setText(label);
        l.setTextColor(Color.WHITE);
        l.setTextSize(17);
        r.addView(l, new LinearLayout.LayoutParams(420, LinearLayout.LayoutParams.WRAP_CONTENT));
        TextView v = new TextView(a);
        v.setTextColor(Color.YELLOW);
        v.setTextSize(17);
        r.addView(v, new LinearLayout.LayoutParams(160, LinearLayout.LayoutParams.WRAP_CONTENT));
        Button minus = new Button(a);
        minus.setText("−");
        minus.setOnClickListener(new View.OnClickListener() { public void onClick(View x) { s.step(-1); } });
        r.addView(minus);
        Button plus = new Button(a);
        plus.setText("+");
        plus.setOnClickListener(new View.OnClickListener() { public void onClick(View x) { s.step(1); } });
        r.addView(plus);
        return v;
    }
}

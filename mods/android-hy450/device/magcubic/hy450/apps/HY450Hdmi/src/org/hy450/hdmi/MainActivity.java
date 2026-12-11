package org.hy450.hdmi;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.View;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.TextView;

/**
 * HDMI input, full screen. Started from the app tile, or from the inputs menu / input switcher, which open the
 * HDMI input's passthrough URI (content://android.media.tv/passthrough/...) with ACTION_VIEW.
 */
public class MainActivity extends Activity implements SurfaceHolder.Callback, HdmiRenderer.Listener {
    private TextView mNoSignal;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.BLACK);
        SurfaceView view = new SurfaceView(this);
        view.getHolder().addCallback(this);
        root.addView(view, new FrameLayout.LayoutParams(-1, -1));
        mNoSignal = new TextView(this);
        mNoSignal.setText("HDMI: no signal");
        mNoSignal.setTextColor(Color.WHITE);
        // opaque: in direct mode the video plane under the UI keeps the last HDMI frame until the renderer blanks it
        mNoSignal.setBackgroundColor(Color.BLACK);
        mNoSignal.setTextSize(32);
        mNoSignal.setGravity(Gravity.CENTER);
        root.addView(mNoSignal, new FrameLayout.LayoutParams(-1, -1));
        setContentView(root);
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
    }

    /** MENU (or the remote's settings/info key) opens the picture panel over the live input. */
    @Override
    public boolean onKeyDown(int keyCode, android.view.KeyEvent event) {
        if (keyCode == android.view.KeyEvent.KEYCODE_MENU || keyCode == android.view.KeyEvent.KEYCODE_SETTINGS
                || keyCode == android.view.KeyEvent.KEYCODE_INFO) {
            try {
                startActivity(new android.content.Intent("org.hy450.picture.PICTURE_SETTINGS")
                        .setPackage("org.hy450.picture").putExtra("source", "hdmi"));
            } catch (android.content.ActivityNotFoundException e) {
                android.util.Log.w("HY450Hdmi", "picture settings not installed");
            }
            return true;
        }
        return super.onKeyDown(keyCode, event);
    }

    @Override
    public void onSignal(final boolean on) {
        runOnUiThread(new Runnable() {
            @Override
            public void run() {
                mNoSignal.setVisibility(on ? View.GONE : View.VISIBLE);
            }
        });
    }

    @Override
    public void surfaceCreated(SurfaceHolder holder) {
        HdmiRenderer.start(this, this, holder.getSurface());
    }

    @Override
    public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {}

    @Override
    public void surfaceDestroyed(SurfaceHolder holder) {
        HdmiRenderer.stop(this);
    }
}

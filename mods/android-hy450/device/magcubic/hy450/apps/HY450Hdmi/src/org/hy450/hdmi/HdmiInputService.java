package org.hy450.hdmi;

import android.content.ComponentName;
import android.content.Context;
import android.media.tv.TvInputHardwareInfo;
import android.media.tv.TvInputInfo;
import android.media.tv.TvInputManager;
import android.media.tv.TvInputService;
import android.net.Uri;
import android.util.Log;
import android.view.Surface;

/**
 * Android TV's view of the HDMI socket. The TV input HAL (device/magcubic/hy450/tvinput) reports one HDMI device;
 * the framework hands it to this service, which turns it into an HDMI TvInputInfo - that is what puts "HDMI" into
 * the inputs menu and the input switcher. Sessions draw the picture themselves into the Surface the framework
 * gives them (HdmiRenderer), instead of a sideband stream the display composer here could not show.
 */
public class HdmiInputService extends TvInputService {
    private static final String TAG = "HY450Hdmi";

    @Override
    public TvInputInfo onHardwareAdded(TvInputHardwareInfo hardwareInfo) {
        if (hardwareInfo.getType() != TvInputHardwareInfo.TV_INPUT_TYPE_HDMI) return null;
        try {
            TvInputInfo info = new TvInputInfo.Builder(this, new ComponentName(this, HdmiInputService.class))
                    .setTvInputHardwareInfo(hardwareInfo)
                    .setLabel("HDMI")
                    .build();
            Log.i(TAG, "HDMI input " + info.getId() + " for hardware " + hardwareInfo.getDeviceId());
            return info;
        } catch (Exception e) {
            Log.e(TAG, "cannot build the HDMI input", e);
            return null;
        }
    }

    @Override
    public String onHardwareRemoved(TvInputHardwareInfo hardwareInfo) {
        return null;
    }

    @Override
    public Session onCreateSession(String inputId) {
        return new HdmiSession(this);
    }

    private static final class HdmiSession extends Session implements HdmiRenderer.Listener {
        private Surface mSurface;

        HdmiSession(Context context) {
            super(context);
        }

        @Override
        public boolean onSetSurface(Surface surface) {
            if (mSurface != null) HdmiRenderer.stop(this);
            mSurface = surface;
            if (surface != null) HdmiRenderer.start(this, this, surface);
            return true;
        }

        @Override
        public boolean onTune(Uri channelUri) {
            notifyVideoUnavailable(TvInputManager.VIDEO_UNAVAILABLE_REASON_TUNING);
            return true;
        }

        @Override
        public void onSignal(boolean on) {
            if (on) notifyVideoAvailable();
            else notifyVideoUnavailable(TvInputManager.VIDEO_UNAVAILABLE_REASON_UNKNOWN);
        }

        @Override
        public void onSetStreamVolume(float volume) {}

        @Override
        public void onSetCaptionEnabled(boolean enabled) {}

        @Override
        public void onRelease() {
            HdmiRenderer.stop(this);
            mSurface = null;
        }
    }
}

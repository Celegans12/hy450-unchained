package org.hy450.hdmi;

import android.view.Surface;

/**
 * The native HDMI renderer (jni/hdmi_jni.cpp): V4L2 capture from the HDMI receiver drawn with GLES into a Surface.
 * One user at a time (the full-screen activity or a TV input session); the listener gets onSignal(boolean).
 */
public final class HdmiRenderer {
    static {
        System.loadLibrary("hy450hdmi_jni");
    }

    /** Called from the native capture thread when the signal comes or goes. */
    public interface Listener {
        void onSignal(boolean on);
    }

    private static Object sOwner;

    public static synchronized void start(Object owner, Listener listener, Surface surface) {
        if (sOwner != null) nativeStop();
        sOwner = owner;
        nativeStart(listener, surface);
    }

    public static synchronized void stop(Object owner) {
        if (sOwner != owner) return;
        nativeStop();
        sOwner = null;
    }

    private static native void nativeStart(Object listener, Surface surface);
    private static native void nativeStop();

    private HdmiRenderer() {}
}

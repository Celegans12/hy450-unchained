package org.hy450.guard;

import android.util.Log;

import java.lang.reflect.Method;
import java.util.ArrayList;

/**
 * Minimal HIDL client for vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer (picture settings).
 * Transaction codes from the MagcubicOS stub (re/guard2/REPORT.md). Only the read/write PQ calls are
 * used; factory, env and key setters are deliberately not exposed.
 */
final class TvServer {
    static final String NAME = "vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer";
    static final int SET_PQ = 102, GET_PQ = 103, SET_MODE = 104, GET_MODE = 105, MODE_LIST = 109;
    // PQ types
    static final int BRIGHTNESS = 1, CONTRAST = 2, SATURATION = 3, HUE = 4, SHARPNESS = 5, COLOR_TEMP = 12;

    private TvServer() {}

    private static Object binder() throws Exception {
        return Class.forName("android.os.HwBinder").getMethod("getService", String.class, String.class)
            .invoke(null, NAME, "default");
    }

    /** Runs one transaction; args are Integer or String; returns the reply parcel (caller reads it). */
    private static Object call(int code, Object... args) throws Exception {
        Class<?> hp = Class.forName("android.os.HwParcel");
        Object req = hp.newInstance(), rep = hp.newInstance();
        hp.getMethod("writeInterfaceToken", String.class).invoke(req, NAME);
        for (Object a : args) {
            if (a instanceof Integer) hp.getMethod("writeInt32", int.class).invoke(req, (Integer) a);
            else hp.getMethod("writeString", String.class).invoke(req, (String) a);
        }
        Object b = binder();
        Method tx = Class.forName("android.os.IHwBinder").getMethod("transact", int.class, hp, hp, int.class);
        tx.invoke(b, code, req, rep, 0);
        hp.getMethod("verifySuccess").invoke(rep);
        hp.getMethod("releaseTemporaryStorage").invoke(req);
        return rep;
    }

    private static int readInt(Object rep) throws Exception {
        return (Integer) Class.forName("android.os.HwParcel").getMethod("readInt32").invoke(rep);
    }

    private static String readString(Object rep) throws Exception {
        return (String) Class.forName("android.os.HwParcel").getMethod("readString").invoke(rep);
    }

    static int getPQ(int type) {
        try { return readInt(call(GET_PQ, type)); } catch (Exception e) { Log.e(Guard.TAG, "getPQ " + type, e); return -1; }
    }

    static boolean setPQ(int type, int value) {
        try { readInt(call(SET_PQ, type, value)); return true; } catch (Exception e) { Log.e(Guard.TAG, "setPQ", e); return false; }
    }

    static String getMode() {
        try { return readString(call(GET_MODE)); } catch (Exception e) { Log.e(Guard.TAG, "getMode", e); return null; }
    }

    static boolean setMode(String name) {
        try { readInt(call(SET_MODE, name)); return true; } catch (Exception e) { Log.e(Guard.TAG, "setMode", e); return false; }
    }

    @SuppressWarnings("unchecked")
    static ArrayList<String> modes() {
        try {
            Object rep = call(MODE_LIST);
            return (ArrayList<String>) Class.forName("android.os.HwParcel").getMethod("readStringVector").invoke(rep);
        } catch (Exception e) {
            Log.e(Guard.TAG, "modes", e);
            return new ArrayList<String>();
        }
    }
}

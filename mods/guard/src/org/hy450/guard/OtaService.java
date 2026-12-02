package org.hy450.guard;

import android.app.Service;
import android.content.Intent;
import android.os.IBinder;
import android.os.UpdateEngine;
import android.os.UpdateEngineCallback;
import android.util.Log;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Hands a full A/B OTA zip (payload.bin + payload_properties.txt, payload stored uncompressed)
 * to the system update_engine. Trigger (system uid only, not exported):
 *   am startservice -n org.hy450.guard/.OtaService --es zip /data/local/tmp/update.zip
 * Progress and result go to logcat tag HY450Guard-OTA. Reboot afterwards to switch slots.
 */
public class OtaService extends Service {
    static final String TAG = "HY450Guard-OTA";
    static final String DEST = "/data/ota_package/hy450-update.zip";
    private UpdateEngine engine;

    @Override public IBinder onBind(Intent i) { return null; }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        final String src = intent != null ? intent.getStringExtra("zip") : null;
        final boolean cancel = intent != null && intent.getBooleanExtra("cancel", false);
        new Thread(new Runnable() { public void run() { work(src, cancel); } }).start();
        return START_NOT_STICKY;
    }

    private void work(String src, boolean cancel) {
        try {
            if (engine == null) {
                engine = new UpdateEngine();
                engine.bind(new UpdateEngineCallback() {
                    @Override public void onStatusUpdate(int status, float percent) {
                        Log.i(TAG, "status=" + status + " progress=" + Math.round(percent * 100) + "%");
                    }
                    @Override public void onPayloadApplicationComplete(int errorCode) {
                        Log.i(TAG, "COMPLETE errorCode=" + errorCode + (errorCode == 0 ? " (SUCCESS: reboot to switch slot)" : " (FAILED: still on the old slot)"));
                    }
                });
            }
            if (cancel) { engine.cancel(); Log.i(TAG, "cancel requested"); return; }
            if (src == null) { Log.e(TAG, "missing --es zip <path>"); return; }

            File dst = new File(DEST);
            if (!src.equals(DEST)) { copy(new File(src), dst); dst.setReadable(true, false); }
            ZipFile z = new ZipFile(dst);
            ZipEntry payload = z.getEntry("payload.bin");
            ZipEntry props = z.getEntry("payload_properties.txt");
            if (payload == null || props == null || payload.getMethod() != ZipEntry.STORED) {
                Log.e(TAG, "zip must contain a STORED payload.bin and payload_properties.txt"); z.close(); return;
            }
            List<String> headers = new ArrayList<String>();
            InputStream in = z.getInputStream(props);
            for (String line : readAll(in).split("\n")) if (line.contains("=")) headers.add(line.trim());
            in.close();
            long offset = payloadOffset(dst, payload);
            long size = payload.getSize();
            z.close();
            Log.i(TAG, "applying " + dst + " offset=" + offset + " size=" + size + " headers=" + headers);
            try { engine.resetStatus(); } catch (Exception ignored) { }
            engine.applyPayload("file://" + dst.getAbsolutePath(), offset, size, headers.toArray(new String[0]));
            Log.i(TAG, "applyPayload accepted; watch status lines");
        } catch (Throwable t) {
            Log.e(TAG, "OTA start failed", t);
        }
    }

    /** Offset of the entry's data = local header offset + 30 + name + extra (read from the local header). */
    static long payloadOffset(File f, ZipEntry e) throws Exception {
        // java.util.zip does not expose the local header offset; scan for it via the local file header signature.
        FileInputStream in = new FileInputStream(f);
        try {
            byte[] hdr = new byte[30];
            long pos = 0;
            byte[] name = e.getName().getBytes("UTF-8");
            while (true) {
                in.getChannel().position(pos);
                if (in.read(hdr) != 30) throw new Exception("local header not found");
                int sig = (hdr[0] & 0xff) | (hdr[1] & 0xff) << 8 | (hdr[2] & 0xff) << 16 | (hdr[3] & 0xff) << 24;
                if (sig != 0x04034b50) throw new Exception("bad zip layout at " + pos);
                int nlen = (hdr[26] & 0xff) | (hdr[27] & 0xff) << 8;
                int xlen = (hdr[28] & 0xff) | (hdr[29] & 0xff) << 8;
                long csize = (hdr[18] & 0xffL) | (hdr[19] & 0xffL) << 8 | (hdr[20] & 0xffL) << 16 | (hdr[21] & 0xffL) << 24;
                byte[] n = new byte[nlen];
                in.read(n);
                long dataStart = pos + 30 + nlen + xlen;
                if (java.util.Arrays.equals(n, name)) return dataStart;
                pos = dataStart + csize;
            }
        } finally { in.close(); }
    }

    static void copy(File a, File b) throws Exception {
        b.getParentFile().mkdirs();
        FileInputStream in = new FileInputStream(a);
        FileOutputStream out = new FileOutputStream(b);
        byte[] buf = new byte[1 << 20]; int n;
        while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
        out.getFD().sync(); out.close(); in.close();
    }

    static String readAll(InputStream in) throws Exception {
        StringBuilder sb = new StringBuilder(); byte[] buf = new byte[4096]; int n;
        while ((n = in.read(buf)) > 0) sb.append(new String(buf, 0, n, "UTF-8"));
        return sb.toString();
    }
}

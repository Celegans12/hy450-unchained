// Host test (javac, with Keystone/Projection compiled against framework.jar): the projection corner remap.
// Run: see tools/run_projection_test.sh
package org.hy450.keystone;

public class ProjectionRemapTest {
    static void check(boolean c, String what) {
        if (!c) throw new AssertionError(what);
        System.out.println("ok  " + what);
    }

    public static void main(String[] a) {
        // only the top-left corner pulled in: LTx=0.1, LTy=0.05
        float[] v = new float[8];
        v[Keystone.LTX] = 0.1f;
        v[Keystone.LTY] = 0.05f;
        float[] h = Projection.remap(v, Projection.MIRROR_H);
        check(h[Keystone.RTX] == 0.1f && h[Keystone.RTY] == 0.05f && h[Keystone.LTX] == 0, "H: top-left -> top-right");
        float[] vv = Projection.remap(v, Projection.MIRROR_V);
        check(vv[Keystone.LBX] == 0.1f && vv[Keystone.LBY] == 0.05f && vv[Keystone.LTX] == 0, "V: top-left -> bottom-left");
        float[] hv = Projection.remap(v, Projection.MIRROR_H | Projection.MIRROR_V);
        check(hv[Keystone.RBX] == 0.1f && hv[Keystone.RBY] == 0.05f, "H+V: top-left -> bottom-right");
        for (int m = 0; m < 4; m++) {
            float[] back = Projection.remap(Projection.remap(v, m), m);
            check(java.util.Arrays.equals(back, v), "involution for mirror " + m);
        }
        // modes: bits as the firmware takes them
        check(Projection.bits(0) == 0 && Projection.bits(1) == 1 && Projection.bits(2) == 3 && Projection.bits(3) == 2,
              "mode bits front 0, rear 1, ceiling 3, ceiling-rear 2");
        // switching ceiling -> rear = V only
        check((Projection.bits(2) ^ Projection.bits(1)) == Projection.MIRROR_V, "ceiling -> rear swaps top/bottom only");
    }
}

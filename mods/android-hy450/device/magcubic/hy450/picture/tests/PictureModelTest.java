import org.hy450.picture.PictureModel;

/** Host test of PictureModel (picture/tests/run_host_test.sh runs it with javac/java). */
public class PictureModelTest {
    static int failures = 0;

    static void check(boolean ok, String what) {
        if (!ok) {
            System.err.println("FAIL: " + what);
            failures++;
        }
    }

    public static void main(String[] a) {
        // standard is neutral: the curve drm_hwcomposer turns into the identity ramp, the neutral shader
        int[] std = PictureModel.defaults("standard");
        check(PictureModel.curveSpec(std).equals("1 3 512 512 512 512 512 512 50 50"), "standard curve");
        check(PictureModel.videoSpec(std).equals("1 50 50 50 2 1 2 1"), "standard video");
        // stock presets
        int[] cinema = PictureModel.defaults("cinema");
        check(PictureModel.curveSpec(cinema).equals("1 3 512 486 420 512 512 512 50 45"), "cinema = warm, contrast 45");
        check(PictureModel.videoSpec(cinema).equals("1 45 50 40 2 1 0 0"), "cinema video");
        int[] vivid = PictureModel.defaults("vivid");
        check(PictureModel.curveSpec(vivid).equals("1 3 448 476 512 512 512 512 50 55"), "vivid = cool");
        check(PictureModel.defaults("computer")[PictureModel.SHARPNESS] == 0, "computer sharpness 0");
        // user white balance
        int[] u = PictureModel.defaults("user");
        u[PictureModel.COLOUR_TEMP] = PictureModel.CT_USER;
        u[PictureModel.R_GAIN] = 500;
        u[PictureModel.B_OFFSET] = 520;
        check(PictureModel.curveSpec(u).equals("1 3 500 512 512 512 512 520 50 50"), "user wb");
        // every spec stays well under PROP_VALUE_MAX (92)
        int[] big = PictureModel.defaults("user");
        for (int i = 0; i < PictureModel.COUNT; i++) big[i] = PictureModel.MAX[i];
        check(PictureModel.curveSpec(big).length() < 92 && PictureModel.videoSpec(big).length() < 92, "length");
        check(PictureModel.clamp(PictureModel.GAMMA, 9) == 4 && PictureModel.clamp(PictureModel.HUE, -3) == 0, "clamp");
        check(PictureModel.format(PictureModel.R_OFFSET, 500).equals("-12"), "offset shown around 0");
        check(PictureModel.KEYS.length == PictureModel.COUNT && PictureModel.LABELS.length == PictureModel.COUNT
                && PictureModel.MAX.length == PictureModel.COUNT && PictureModel.STEP.length == PictureModel.COUNT
                && PictureModel.HDMI_ONLY.length == PictureModel.COUNT, "table sizes");
        if (failures > 0) {
            System.err.println(failures + " failure(s)");
            System.exit(1);
        }
        System.out.println("PictureModel host test: all checks passed");
    }
}

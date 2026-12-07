// Host test for TiltModel (no Android needed): tools/run_host_tests.sh
import org.hy450.keystone.TiltModel;
public class TiltModelTest {
    // Forward-projects the corrected panel quad with the same pinhole model and checks that it
    // lands as an axis-aligned rectangle of the picture's aspect on the wall.
    static double[] wall(double u, double v, double theta, double tr, double shift) {
        double a = 1 / (2 * tr), b = a * 9 / 16, c = shift * b, t = Math.toRadians(theta);
        double x = u * a, y = v * b + c, z = 1;
        double yr = y * Math.cos(t) + z * Math.sin(t), zr = -y * Math.sin(t) + z * Math.cos(t);
        return new double[] {x / zr, yr / zr};
    }
    public static void main(String[] args) {
        int fail = 0;
        for (double shift : new double[] {0, 0.5, 1.0})
        for (double th : new double[] {-30, -15, -5, 0, 5, 15, 30}) {
            double[] in = TiltModel.insetsForPitch(th, 0.618, shift);
            // insets -> panel u,v (v up)
            double[][] q = {
                {-1 + 2 * in[2], 1 - 2 * in[3]},   // LT
                {1 - 2 * in[4], 1 - 2 * in[5]},    // RT
                {1 - 2 * in[6], -1 + 2 * in[7]},   // RB
                {-1 + 2 * in[0], -1 + 2 * in[1]},  // LB
            };
            double[][] w = new double[4][];
            for (int i = 0; i < 4; i++) w[i] = wall(q[i][0], q[i][1], th, 0.618, shift);
            double width = w[1][0] - w[0][0], height = w[0][1] - w[3][1];
            double err = Math.abs(w[0][1] - w[1][1]) + Math.abs(w[3][1] - w[2][1])
                    + Math.abs(w[0][0] - w[3][0]) + Math.abs(w[1][0] - w[2][0])
                    + Math.abs(w[0][0] + w[1][0]);
            double aspect = width / height;
            boolean inside = true;
            for (double x : in) inside &= x >= -1e-9 && x < 0.5;
            boolean ok = err < 1e-9 && Math.abs(aspect - 16.0 / 9) < 1e-6 && inside;
            if (!ok) fail++;
            System.out.printf("shift %.1f pitch %+5.1f  LT %.3f,%.3f RT %.3f,%.3f RB %.3f,%.3f LB %.3f,%.3f  rect-err %.1e aspect %.4f %s%n",
                shift, th, in[2], in[3], in[4], in[5], in[6], in[7], in[0], in[1], err, aspect, ok ? "OK" : "FAIL");
        }
        System.out.printf("pitch from (0.17,0,0.98): %.2f deg%n", TiltModel.pitchDegrees(0.1736, 0, 0.9848));
        System.exit(fail == 0 ? 0 : 1);
    }
}

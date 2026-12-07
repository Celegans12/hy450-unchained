/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

/**
 * Auto keystone geometry, written from the pinhole model (no vendor code).
 *
 * The lens sits at the origin and looks along +z. A panel point (u, v), u and v in [-1, 1]
 * (v up), leaves the lens along (u * a, v * b + c, 1): a = tan(half horizontal angle),
 * b = tan(half vertical angle) = a * 9 / 16, c = lens shift (how far the picture centre sits
 * above the lens axis, in the same tangent units; 0 = centred). The projector is pitched by
 * theta (positive = front raised), the wall is vertical and faces the projector.
 *
 * Tilted, the panel rectangle lands on the wall as a trapezoid (wider at the far edge). The
 * correction is the largest picture of the original aspect that fits inside it, standing on its
 * narrow edge and centred left/right. Its four corners, taken back through the lens onto the
 * panel, give the corner insets that SurfaceFlinger warps the frame into.
 *
 * Insets are fractions of the width/height pointing into the picture, in the stock
 * transaction-1050 order: LBx, LBy, LTx, LTy, RTx, RTy, RBx, RBy.
 */
public final class TiltModel {
    private TiltModel() {}

    /** Projector pitch in degrees from an accelerometer sample. fwd/side/up already mapped. */
    public static double pitchDegrees(double fwd, double side, double up) {
        // At rest an accelerometer reads +1 g along the axis that points up, so a raised front
        // shows as a positive reading on the forward axis.
        return Math.toDegrees(Math.atan2(fwd, Math.sqrt(side * side + up * up)));
    }

    /**
     * Corner insets that cancel a pitch of thetaDeg.
     *
     * @param throwRatio projection distance / picture width (sets a = 1 / (2 * throwRatio))
     * @param lensShift  picture-centre offset above the lens axis, in units of the half height
     *                   (0 = centred, 1 = the bottom edge on the lens axis)
     */
    public static double[] insetsForPitch(double thetaDeg, double throwRatio, double lensShift) {
        final double[] none = new double[8];
        if (!(throwRatio > 0.05) || Math.abs(thetaDeg) < 1e-3) return none;
        final double a = 1.0 / (2.0 * throwRatio);
        final double b = a * 9.0 / 16.0;
        final double c = lensShift * b;
        final double t = Math.toRadians(thetaDeg);
        final double cos = Math.cos(t), sin = Math.sin(t);

        // Wall coordinates of the top (v = 1) and bottom (v = -1) edges. Rotating a ray
        // (x, y, 1) up by theta gives (x, y cos + sin, -y sin + cos).
        final double yt = 1 * b + c, yb = -1 * b + c;
        final double zt = -yt * sin + cos, zb = -yb * sin + cos;
        if (zt <= 1e-6 || zb <= 1e-6) return none;
        final double wallYt = (yt * cos + sin) / zt, wallYb = (yb * cos + sin) / zb;
        final double halfWt = a / zt, halfWb = a / zb; // half widths of the top/bottom edges

        // Largest rectangle with the picture's aspect (a / b) standing on the narrow edge.
        final double aspect = a / b;
        final boolean topNarrow = halfWt < halfWb;
        double halfW = Math.min(halfWt, halfWb);
        double h = 2 * halfW / aspect;
        final double span = wallYt - wallYb;
        if (h > span) {
            h = span;
            halfW = h * aspect / 2;
        }
        final double rTop = topNarrow ? wallYt : wallYb + h;
        final double rBot = rTop - h;

        // Back onto the panel: un-rotate the wall point (X, Y, 1) and divide by z.
        final double[] lt = toPanel(-halfW, rTop, a, b, c, cos, sin);
        final double[] rt = toPanel(halfW, rTop, a, b, c, cos, sin);
        final double[] rb = toPanel(halfW, rBot, a, b, c, cos, sin);
        final double[] lb = toPanel(-halfW, rBot, a, b, c, cos, sin);
        if (lt == null || rt == null || rb == null || lb == null) return none;

        // (u, v) -> insets: x from the near side edge, y from the near top/bottom edge.
        return new double[] {
            (lb[0] + 1) / 2, (lb[1] + 1) / 2, // LB: from the left, from the bottom
            (lt[0] + 1) / 2, (1 - lt[1]) / 2, // LT: from the left, from the top
            (1 - rt[0]) / 2, (1 - rt[1]) / 2, // RT: from the right, from the top
            (1 - rb[0]) / 2, (rb[1] + 1) / 2, // RB: from the right, from the bottom
        };
    }

    private static double[] toPanel(double x, double y, double a, double b, double c,
            double cos, double sin) {
        // Inverse rotation (the transpose) of the wall vector (x, y, 1).
        final double rx = x;
        final double ry = y * cos - 1 * sin;
        final double rz = y * sin + 1 * cos;
        if (rz <= 1e-9) return null;
        return new double[] {(rx / rz) / a, (ry / rz - c) / b};
    }
}

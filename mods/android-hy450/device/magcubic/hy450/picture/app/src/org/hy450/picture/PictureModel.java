package org.hy450.picture;

/**
 * The picture settings and what they turn into, without any Android dependency (host-tested by
 * picture/tests/PictureModelTest.java).
 *
 * Two sources keep separate settings: the Android UI and the HDMI input. Each has a picture mode; each (source, mode)
 * pair keeps its own values, starting from the stock presets of the vendor's pq_picturemode.ini ([HDMI1] rows).
 *
 * Where each value goes:
 *  - curve (drm_hwcomposer -> CRTC GAMMA_LUT, everything on the panel): gamma, colour temperature / white balance,
 *    brightness, contrast. Spec "1 GAMMA RG GG BG RO GO BO BRIGHTNESS CONTRAST" (hy450/Hy450Picture.h).
 *  - video (HY450Hdmi shader + receiver V4L2 controls, HDMI only): saturation, hue, sharpness, TNR, SNR, dynamic
 *    contrast (DCI), black extension. Spec "1 SAT HUE SHARP TNR SNR DCI BE".
 */
public final class PictureModel {
    private PictureModel() {}

    public static final String SOURCE_UI = "ui";
    public static final String SOURCE_HDMI = "hdmi";

    // value indices
    public static final int BRIGHTNESS = 0, CONTRAST = 1, SATURATION = 2, HUE = 3, SHARPNESS = 4, GAMMA = 5,
            COLOUR_TEMP = 6, R_GAIN = 7, G_GAIN = 8, B_GAIN = 9, R_OFFSET = 10, G_OFFSET = 11, B_OFFSET = 12,
            TNR = 13, SNR = 14, DCI = 15, BLACK_EXT = 16, COUNT = 17;

    public static final String[] KEYS = {"brightness", "contrast", "saturation", "hue", "sharpness", "gamma",
            "colour_temp", "r_gain", "g_gain", "b_gain", "r_offset", "g_offset", "b_offset", "tnr", "snr", "dci",
            "black_ext"};
    public static final String[] LABELS = {"Brightness", "Contrast", "Saturation", "Hue", "Sharpness", "Gamma",
            "Colour temperature", "Red gain", "Green gain", "Blue gain", "Red offset", "Green offset", "Blue offset",
            "Noise reduction (temporal)", "Noise reduction (spatial)", "Dynamic contrast", "Black extension"};
    public static final int[] MIN = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0};
    public static final int[] MAX = {100, 100, 100, 100, 100, 4, 3, 1023, 1023, 1023, 1023, 1023, 1023, 3, 3, 3, 3};
    public static final int[] STEP = {1, 1, 1, 1, 1, 1, 1, 4, 4, 4, 2, 2, 2, 1, 1, 1, 1};
    /** Only meaningful for the HDMI input (the shader or the receiver applies them). */
    public static final boolean[] HDMI_ONLY = {false, false, true, true, true, false, false, false, false, false,
            false, false, false, true, true, true, true};

    public static final String[] GAMMA_NAMES = {"1.8", "2.0", "2.1", "2.2", "2.4"};
    /** Stock numbering for 0..2 (pq_picturemode.ini: 0 standard, 1 cool, 2 warm); 3 = own white balance. */
    public static final int CT_NORMAL = 0, CT_COOL = 1, CT_WARM = 2, CT_USER = 3;
    public static final String[] COLOUR_TEMP_NAMES = {"Normal", "Cool", "Warm", "User"};
    public static final String[] LEVEL_NAMES = {"Off", "Low", "Middle", "High"};

    /**
     * White balance gains per colour temperature, on the display firmware's scale (512 = 1.0). The stock
     * pq_colortemp.ini is flat (every gain 512), so on stock "cool" and "warm" looked the same as "normal"; these
     * are our own starting points [I, to be tuned on the wall], about 8000 K and 5500 K from the panel's white.
     */
    public static final int[][] CT_GAINS = {{512, 512, 512}, {448, 476, 512}, {512, 486, 420}};

    public static final String[] MODES_UI = {"standard", "vivid", "cinema", "game", "user"};
    public static final String[] MODES_HDMI = {"standard", "vivid", "cinema", "game", "computer", "user"};
    public static final String[] MODE_NAMES_UI = {"Standard", "Vivid", "Cinema", "Game", "User"};
    public static final String[] MODE_NAMES_HDMI = {"Standard", "Vivid", "Cinema", "Game", "Computer", "User"};

    public static String[] modes(String source) {
        return SOURCE_HDMI.equals(source) ? MODES_HDMI : MODES_UI;
    }

    public static String[] modeNames(String source) {
        return SOURCE_HDMI.equals(source) ? MODE_NAMES_HDMI : MODE_NAMES_UI;
    }

    /**
     * Stock presets ([HDMI1] of pq_picturemode.ini): brightness, contrast, saturation, hue, sharpness, tnr, snr,
     * colour temperature, gamma level, dci, black extension. "user" starts as standard.
     */
    public static int[] defaults(String mode) {
        int[] s; // b, c, sat, hue, sharp, tnr, snr, ct, gamma, dci, be
        switch (mode) {
            case "cinema":   s = new int[] {50, 45, 45, 50, 40, 2, 1, CT_WARM, 3, 0, 0}; break;
            case "vivid":    s = new int[] {50, 55, 60, 50, 60, 2, 1, CT_COOL, 3, 3, 1}; break;
            case "game":     s = new int[] {50, 50, 50, 50, 50, 1, 0, CT_NORMAL, 3, 0, 0}; break;
            case "computer": s = new int[] {50, 50, 50, 50, 0, 0, 0, CT_NORMAL, 3, 0, 0}; break;
            default:         s = new int[] {50, 50, 50, 50, 50, 2, 1, CT_NORMAL, 3, 2, 1}; break;
        }
        int[] v = new int[COUNT];
        v[BRIGHTNESS] = s[0];
        v[CONTRAST] = s[1];
        v[SATURATION] = s[2];
        v[HUE] = s[3];
        v[SHARPNESS] = s[4];
        v[TNR] = s[5];
        v[SNR] = s[6];
        v[COLOUR_TEMP] = s[7];
        v[GAMMA] = s[8];
        v[DCI] = s[9];
        v[BLACK_EXT] = s[10];
        v[R_GAIN] = v[G_GAIN] = v[B_GAIN] = 512;
        v[R_OFFSET] = v[G_OFFSET] = v[B_OFFSET] = 512;
        return v;
    }

    public static int clamp(int index, int value) {
        return Math.max(MIN[index], Math.min(MAX[index], value));
    }

    /** The curve for drm_hwcomposer. */
    public static String curveSpec(int[] v) {
        int[] g;
        int[] o;
        if (v[COLOUR_TEMP] == CT_USER) {
            g = new int[] {v[R_GAIN], v[G_GAIN], v[B_GAIN]};
            o = new int[] {v[R_OFFSET], v[G_OFFSET], v[B_OFFSET]};
        } else {
            g = CT_GAINS[Math.max(0, Math.min(2, v[COLOUR_TEMP]))];
            o = new int[] {512, 512, 512};
        }
        return "1 " + v[GAMMA] + " " + g[0] + " " + g[1] + " " + g[2] + " " + o[0] + " " + o[1] + " " + o[2] + " "
                + v[BRIGHTNESS] + " " + v[CONTRAST];
    }

    /** The HDMI video settings for HY450Hdmi. */
    public static String videoSpec(int[] v) {
        return "1 " + v[SATURATION] + " " + v[HUE] + " " + v[SHARPNESS] + " " + v[TNR] + " " + v[SNR] + " " + v[DCI]
                + " " + v[BLACK_EXT];
    }

    /** How a value is shown in the panel. */
    public static String format(int index, int value) {
        switch (index) {
            case GAMMA: return GAMMA_NAMES[value];
            case COLOUR_TEMP: return COLOUR_TEMP_NAMES[value];
            case TNR: case SNR: case DCI: case BLACK_EXT: return LEVEL_NAMES[value];
            case R_OFFSET: case G_OFFSET: case B_OFFSET: return String.valueOf(value - 512);
            default: return String.valueOf(value);
        }
    }

    /** True for values shown as a bar (not a list of names). */
    public static boolean isSlider(int index) {
        return index != GAMMA && index != COLOUR_TEMP && index != TNR && index != SNR && index != DCI
                && index != BLACK_EXT;
    }
}

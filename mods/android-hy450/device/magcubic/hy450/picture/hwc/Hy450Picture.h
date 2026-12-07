/*
 * HY450 picture controls in drm_hwcomposer.
 *
 * The H713 AFBD CRTC has one colour stage that sits after the planes are mixed: three 1024-sample gamma banks
 * (GAMMA_LUT) at the LVDS output, with a diagonal CTM folded into them. Everything on the panel goes through it:
 * the Android UI, video, and HDMI-in (which our HY450Hdmi app draws with GLES on an ordinary layer). This module
 * turns a short curve description, kept in system properties by the HY450Picture settings app, into that LUT.
 *
 * Properties (all optional; nothing set = the kernel's identity ramp, as before):
 *   sys.hy450.pq.source          "ui" (default) or "hdmi"; set by HY450Hdmi while it shows the input
 *   sys.hy450.pq.<source>        live curve while the user moves a slider (wins over the persisted one)
 *   persist.sys.hy450.pq.<source> persisted curve, restored by init at boot
 *   persist.sys.hy450.pq.enable  "0" = bypass (kill switch)
 *
 * Curve spec, version 1, ten integers separated by spaces:
 *   1 GAMMA RGAIN GGAIN BGAIN ROFF GOFF BOFF BRIGHTNESS CONTRAST
 *   GAMMA      0..4      = exponent 1.8 2.0 2.1 2.2 2.4 over the panel's 2.2 (3 = straight), as the vendor's levels
 *   *GAIN      0..1023   512 = 1.0 (the display firmware's white balance scale)
 *   *OFF       0..1023   512 = 0, one step = 1/1024 of full scale
 *   BRIGHTNESS 0..100    50 = 0; black level, +-0.2 of full scale at the ends
 *   CONTRAST   0..100    50 = 1.0; gain from black, 0.5 .. 1.5
 * Example (neutral): "1 3 512 512 512 512 512 512 50 50"
 */
#pragma once

#include <drm/drm_mode.h>

#include <cstddef>
#include <functional>
#include <optional>
#include <string>
#include <vector>

namespace android::drm_hwcomposer::hy450 {

struct PictureCurve {
  int gamma_level = 3;
  int gain[3] = {512, 512, 512};
  int offset[3] = {512, 512, 512};
  int brightness = 50;
  int contrast = 50;
};

/* Parses a version-1 spec; nullopt for anything malformed or out of range. */
std::optional<PictureCurve> ParseCurve(const std::string &spec);

/* The GAMMA_LUT contents (16-bit samples, the kernel takes the top 12) for a curve. Entry 0 is always black. */
std::vector<drm_color_lut> BuildLut(const PictureCurve &curve, size_t size);

/* The spec wanted now for the shown source, "" for bypass. Cached; the watcher keeps it current. */
std::string CurrentSpec();

/* Starts the property watcher once. on_change runs on the watcher's thread whenever CurrentSpec() changes. */
void StartWatcher(std::function<void()> on_change);

}  // namespace android::drm_hwcomposer::hy450

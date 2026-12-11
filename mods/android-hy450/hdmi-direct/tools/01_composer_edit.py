#!/usr/bin/env python3
"""HDMI direct path, composer side: edits ~/aosp17/external/drm_hwcomposer in place (run in WSL).

Each replacement must match exactly once; the script refuses to run twice (the marker text is checked first).
02_make_patch.sh turns the result into patches/0054-*.patch against the pristine copies in ~/hdmi-direct-orig.
"""
import os
import sys

TREE = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/aosp17/external/drm_hwcomposer")


def edit(rel, pairs):
    path = os.path.join(TREE, rel)
    with open(path) as f:
        s = f.read()
    if "HY450 HDMI direct" in s:
        sys.exit(f"{rel}: already edited")
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            sys.exit(f"{rel}: expected one match, found {n}:\n{old}")
        s = s.replace(old, new)
    with open(path, "w") as f:
        f.write(s)
    print(f"edited {rel}")


edit("bufferinfo/BufferInfo.h", [(
    """constexpr int kBufferMaxPlanes = 4;
""",
    """constexpr int kBufferMaxPlanes = 4;

/* HY450 HDMI direct: a buffer allocated with this vendor usage bit (GRALLOC_USAGE_PRIVATE_3, unused by Arm
 * gralloc) and format NV16 is a stand-in for the H713 HDMI capture ring. It only carries format and geometry:
 * the AFBD video plane, put into its "hdmi-ring" mode, scans out the firmware's capture ring instead of the
 * buffer (org.hy450.hdmi direct mode). */
constexpr uint64_t kHy450HdmiRingUsage = 1ULL << 31;
"""), (
    """  BufferBlendMode blend_mode = BufferBlendMode::kUndefined;
""",
    """  BufferBlendMode blend_mode = BufferBlendMode::kUndefined;

  /* HY450 HDMI direct: see kHy450HdmiRingUsage. */
  bool hdmi_ring = false;
""")])

edit("bufferinfo/BufferInfoMapperMetadata.cpp", [(
    """#include <cutils/native_handle.h>
""",
    """#include <cutils/native_handle.h>
#include <drm/drm_fourcc.h>
"""), (
    """  err = GetFds(handle, &bi);
""",
    """  /* HY450 HDMI direct: the HDMI ring stand-in (kHy450HdmiRingUsage). The AFBD driver programs the ring's line
   * pitch from the framebuffer and requires pitch == ALIGN(width, 16) (INCAP rowbyte); Arm gralloc pads YUV
   * lines to 128 bytes. The buffer's memory is never scanned out in ring mode, so the framebuffer gets the
   * ring's pitch (never more than the buffer's own, so the kernel's size check still holds). */
  if ((usage & kHy450HdmiRingUsage) != 0 && bi.format == DRM_FORMAT_NV16 &&
      layouts.size() == 2) {
    const uint32_t ring_pitch = (bi.width + 15U) & ~15U;
    if (ring_pitch <= bi.pitches[0] && ring_pitch <= bi.pitches[1]) {
      bi.hdmi_ring = true;
      bi.pitches[0] = ring_pitch;
      bi.pitches[1] = ring_pitch;
    } else {
      ALOGE("HDMI ring buffer %ux%u: pitch %u/%u below the ring's %u", bi.width,
            bi.height, bi.pitches[0], bi.pitches[1], ring_pitch);
    }
  }

  err = GetFds(handle, &bi);
""")])

edit("drm/DrmPlane.h", [(
    """  DrmProperty color_pipeline_property_;
""",
    """  DrmProperty color_pipeline_property_;
  /* HY450 HDMI direct: the H713 AFBD video plane's "hdmi-ring" switch (optional) */
  DrmProperty hdmi_ring_property_;
""")])

edit("drm/DrmPlane.cpp", [(
    """  GetPlaneProperty("IN_FENCE_FD", in_fence_fd_property_, Presence::kOptional);
""",
    """  GetPlaneProperty("IN_FENCE_FD", in_fence_fd_property_, Presence::kOptional);

  /* HY450 HDMI direct: 1 = scan out the HDMI capture ring, the framebuffer gives only format and geometry */
  GetPlaneProperty("hdmi-ring", hdmi_ring_property_, Presence::kOptional);
"""), (
    """  auto format = layer->bi->format;
  if (!IsFormatSupported(format)) {
""",
    """  /* HY450 HDMI direct: the ring stand-in means nothing on a plane that cannot follow the ring */
  if (layer->bi->hdmi_ring && !hdmi_ring_property_) {
    return false;
  }

  auto format = layer->bi->format;
  if (!IsFormatSupported(format)) {
"""), (
    """  if (rotation_property_ &&
      !rotation_property_.AtomicSet(pset, ToDrmRotation(layer.pi.transform))) {
    return -EINVAL;
  }
""",
    """  if (rotation_property_ &&
      !rotation_property_.AtomicSet(pset, ToDrmRotation(layer.pi.transform))) {
    return -EINVAL;
  }

  /* HY450 HDMI direct: every commit says which mode the plane is in (a decoded video frame after HDMI must
   * not inherit the ring mode) */
  if (hdmi_ring_property_ &&
      !hdmi_ring_property_.AtomicSet(pset, layer.bi->hdmi_ring ? 1 : 0)) {
    return -EINVAL;
  }
"""), (
    """      !src_w_property_.AtomicSet(pset, 0) ||
      !src_h_property_.AtomicSet(pset, 0)) {
    return -EINVAL;
  }

  // Always reset COLOR_PIPELINE""",
    """      !src_w_property_.AtomicSet(pset, 0) ||
      !src_h_property_.AtomicSet(pset, 0)) {
    return -EINVAL;
  }

  /* HY450 HDMI direct: a disabled plane leaves the ring mode */
  if (hdmi_ring_property_ && !hdmi_ring_property_.AtomicSet(pset, 0)) {
    return -EINVAL;
  }

  // Always reset COLOR_PIPELINE""")])

edit("compositor/GenericCompositionPlanner.h", [(
    """  static uint32_t CalcPixOps(const std::vector<const HwcLayer*>& layers,
                             size_t first_z, size_t size);
""",
    """  static uint32_t CalcPixOps(const std::vector<const HwcLayer*>& layers,
                             size_t first_z, size_t size);
  /* HY450 HDMI direct */
  static bool IsHdmiRingLayer(const HwcLayer* layer);
  static void ReportHdmiRing(const std::vector<const HwcLayer*>& layers,
                             const ValidatedComposition& composition);
""")])

edit("compositor/GenericCompositionPlanner.cpp", [(
    """#include <algorithm>
#include <cstddef>
""",
    """#include <cutils/properties.h>

#include <algorithm>
#include <atomic>
#include <cstddef>
"""), (
    """auto GenericCompositionPlanner::ValidateDisplay(
    const ICompositorDisplay* display) -> ValidationResult {
  const auto layers = display->GetOrderLayersByZPos();

  const FlatteningController* flatcon = display->GetFlatCon();
  if (flatcon != nullptr && flatcon->ShouldFlatten()) {
    return {.composition = GetFlattenedComposition(layers,
                                                   FlattenReason::kStaticScene),
            .short_circuited = false};
  }
""",
    """auto GenericCompositionPlanner::ValidateDisplay(
    const ICompositorDisplay* display) -> ValidationResult {
  const auto layers = display->GetOrderLayersByZPos();
  auto result = ValidateLayers(display, layers);
  ReportHdmiRing(layers, result.composition);
  return result;
}

/* HY450 HDMI direct: the layer stands in for the HDMI capture ring (BufferInfo::hdmi_ring). Its buffer holds no
 * picture, so it must never be composed by the GPU: no flattening of a scene that has it, and the client range
 * avoids it. */
bool GenericCompositionPlanner::IsHdmiRingLayer(const HwcLayer* layer) {
  const auto& bi = layer->GetLayerData().bi;
  return bi && bi->hdmi_ring;
}

/* HY450 HDMI direct: vendor.hwc.hdmi_ring = on (the ring layer goes to a plane), refused (it would be composed
 * by the GPU: the HDMI app falls back to its GPU path), off (no ring layer). Written on change only. */
void GenericCompositionPlanner::ReportHdmiRing(
    const std::vector<const HwcLayer*>& layers,
    const ValidatedComposition& composition) {
  static std::atomic<int> last{-1};
  int state = 0;
  for (const auto* layer : layers) {
    if (!IsHdmiRingLayer(layer)) {
      continue;
    }
    auto it = composition.composition_types.find(layer);
    const bool device = it != composition.composition_types.end() &&
                        it->second == CompositionType::kDevice;
    state = device ? 1 : 2;
    if (!device) {
      break;
    }
  }
  if (last.exchange(state) != state) {
    static const char* const kNames[] = {"off", "on", "refused"};
    property_set("vendor.hwc.hdmi_ring", kNames[state]);
    ALOGI("HDMI ring layer: %s", kNames[state]);
  }
}

auto GenericCompositionPlanner::ValidateLayers(
    const ICompositorDisplay* display,
    const std::vector<const HwcLayer*>& layers) -> ValidationResult {
  const bool hdmi_ring = std::any_of(layers.begin(), layers.end(),
                                     IsHdmiRingLayer);

  const FlatteningController* flatcon = display->GetFlatCon();
  if (flatcon != nullptr && flatcon->ShouldFlatten() && !hdmi_ring) {
    return {.composition = GetFlattenedComposition(layers,
                                                   FlattenReason::kStaticScene),
            .short_circuited = false};
  }
"""), (
    """  if (CompositionPlanner::LayersUseDifferentColorGamuts(layers) &&
      !display->UseColorPipeline()) {""",
    """  if (CompositionPlanner::LayersUseDifferentColorGamuts(layers) &&
      !display->UseColorPipeline() && !hdmi_ring) {"""), (
    """       z_order < std::min(first_z + size, layers.size()); ++z_order) {
    pixops += layers[z_order]->GetPixOps();
  }""",
    """       z_order < std::min(first_z + size, layers.size()); ++z_order) {
    pixops += layers[z_order]->GetPixOps();
    /* HY450 HDMI direct: a client range with the ring layer in it is never the cheapest */
    if (IsHdmiRingLayer(layers[z_order])) {
      pixops += 1U << 28;
    }
  }""")])

# ValidateLayers needs a declaration next to ValidateDisplay
path = os.path.join(TREE, "compositor/GenericCompositionPlanner.h")
with open(path) as f:
    s = f.read()
old = """  ValidationResult ValidateDisplay(const ICompositorDisplay* display) override;
"""
assert s.count(old) == 1, "GenericCompositionPlanner.h: ValidateDisplay declaration"
s = s.replace(old, old + """
 private:
  /* HY450 HDMI direct: the upstream ValidateDisplay body, wrapped to report the ring layer's placement */
  ValidationResult ValidateLayers(const ICompositorDisplay* display,
                                  const std::vector<const HwcLayer*>& layers);
""")
with open(path, "w") as f:
    f.write(s)
print("edited compositor/GenericCompositionPlanner.h (ValidateLayers)")

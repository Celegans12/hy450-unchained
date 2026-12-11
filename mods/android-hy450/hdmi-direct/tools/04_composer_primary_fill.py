#!/usr/bin/env python3
"""0054 revision 2 (device test 2026-12-11): keep the primary plane on with a transparent buffer whenever a commit
uses only the video plane. simple-KMS refuses a CRTC without its primary plane ("primary plane missing", -EINVAL),
which made the composer report the ring layer "refused" one frame after it went up; the same holds for V8 when a
video layer is the only layer. Run in WSL after 01_composer_edit.py; then 02_make_patch.sh.
"""
import os
import sys

TREE = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/aosp17/external/drm_hwcomposer")


def edit(rel, pairs):
    path = os.path.join(TREE, rel)
    with open(path) as f:
        s = f.read()
    if "HY450 primary fill" in s:
        sys.exit(f"{rel}: already edited")
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            sys.exit(f"{rel}: expected one match, found {n}:\n{old}")
        s = s.replace(old, new)
    with open(path, "w") as f:
        f.write(s)
    print(f"edited {rel}")


edit("drm/DrmPlane.h", [(
    """  auto AtomicDisablePlane(drmModeAtomicReq &pset) -> int;
""",
    """  auto AtomicDisablePlane(drmModeAtomicReq &pset) -> int;
  /* HY450 primary fill: the whole display, 1:1, at the top of the zpos range (above the video plane) */
  auto AtomicSetFill(drmModeAtomicReq &pset, uint32_t fb_id, uint32_t crtc_id,
                     uint32_t width, uint32_t height) -> int;
""")])

edit("drm/DrmPlane.cpp", [(
    """auto DrmPlane::AtomicDisablePlane(drmModeAtomicReq &pset) -> int {
""",
    """/* HY450 primary fill: see DrmAtomicStateManager::Hy450PrimaryFill */
auto DrmPlane::AtomicSetFill(drmModeAtomicReq &pset, uint32_t fb_id,
                             uint32_t crtc_id, uint32_t width, uint32_t height)
    -> int {
  if (!crtc_property_.AtomicSet(pset, crtc_id) ||
      !fb_property_.AtomicSet(pset, fb_id) ||
      !crtc_x_property_.AtomicSet(pset, 0) ||
      !crtc_y_property_.AtomicSet(pset, 0) ||
      !crtc_w_property_.AtomicSet(pset, width) ||
      !crtc_h_property_.AtomicSet(pset, height) ||
      !src_x_property_.AtomicSet(pset, 0) ||
      !src_y_property_.AtomicSet(pset, 0) ||
      !src_w_property_.AtomicSet(pset, uint64_t(width) << 16) ||
      !src_h_property_.AtomicSet(pset, uint64_t(height) << 16)) {
    return -EINVAL;
  }
  if (zpos_property_ && !zpos_property_.IsImmutable()) {
    auto [ret, max] = zpos_property_.RangeMax();
    if (ret != 0 || !zpos_property_.AtomicSet(pset, max)) {
      return -EINVAL;
    }
  }
  if (rotation_property_ &&
      !rotation_property_.AtomicSet(pset, DRM_MODE_ROTATE_0)) {
    return -EINVAL;
  }
  if (alpha_property_ && !alpha_property_.AtomicSet(pset, UINT16_MAX)) {
    return -EINVAL;
  }
  if (hdmi_ring_property_ && !hdmi_ring_property_.AtomicSet(pset, 0)) {
    return -EINVAL;
  }
  return 0;
}

auto DrmPlane::AtomicDisablePlane(drmModeAtomicReq &pset) -> int {
""")])

edit("drm/DrmAtomicStateManager.h", [(
    """  DrmDisplayPipeline *pipe_{};
""",
    """  DrmDisplayPipeline *pipe_{};

  /* HY450 primary fill: a transparent (all-zero ABGR8888) dumb buffer for the primary plane while only the video
   * plane carries a layer. Created once per size, kept for the process lifetime. */
  auto Hy450PrimaryFill(uint32_t width, uint32_t height) -> uint32_t;
  uint32_t hy450_fill_fb_{};
  uint32_t hy450_fill_w_{};
  uint32_t hy450_fill_h_{};
""")])

edit("drm/DrmAtomicStateManager.cpp", [(
    """#include <sync/sync.h>
""",
    """#include <drm/drm_fourcc.h>
#include <sync/sync.h>
#include <sys/mman.h>
#include <xf86drm.h>
#include <xf86drmMode.h>

#include <cstring>
"""), (
    """bool DrmAtomicStateManager::SetCompositionIfNeeded(const AtomicCommitArgs &args,
                                                   DrmAtomicRequest &request) {
""",
    """/* HY450 primary fill: the AFBD driver is a simple-KMS pipe, whose CRTC check refuses any commit without the
 * primary plane ("primary plane missing"). When the only layer goes to the video plane (the HDMI ring stand-in, or a
 * full-screen decoded video with nothing over it), the primary carries this buffer instead: all zero = alpha 0 in
 * ABGR8888, laid over the video at the top of its zpos range (h713_afbd_route: alpha format above zpos 1 = overlay
 * selector, ABGR byte order through the osd word, the format SurfaceFlinger's UI layers already use there). */
auto DrmAtomicStateManager::Hy450PrimaryFill(uint32_t width, uint32_t height)
    -> uint32_t {
  if (hy450_fill_fb_ != 0 && hy450_fill_w_ == width && hy450_fill_h_ == height) {
    return hy450_fill_fb_;
  }
  if (pipe_->device == nullptr || width == 0 || height == 0) {
    return 0;
  }
  const int fd = *pipe_->device->GetFd();
  if (hy450_fill_fb_ != 0) {
    drmModeRmFB(fd, hy450_fill_fb_);  // the old size's buffer stays allocated (a mode change, rare)
    hy450_fill_fb_ = 0;
  }
  drm_mode_create_dumb creq{};
  creq.width = width;
  creq.height = height;
  creq.bpp = 32;
  if (drmIoctl(fd, DRM_IOCTL_MODE_CREATE_DUMB, &creq) != 0) {
    ALOGE("HY450 primary fill: CREATE_DUMB %ux%u failed: %d", width, height, errno);
    return 0;
  }
  drm_mode_map_dumb mreq{};
  mreq.handle = creq.handle;
  if (drmIoctl(fd, DRM_IOCTL_MODE_MAP_DUMB, &mreq) == 0) {
    void *map = mmap(nullptr, creq.size, PROT_READ | PROT_WRITE, MAP_SHARED, fd,
                     static_cast<off_t>(mreq.offset));
    if (map != MAP_FAILED) {
      memset(map, 0, creq.size);
      munmap(map, creq.size);
    }
  }
  uint32_t handles[4] = {creq.handle};
  uint32_t pitches[4] = {creq.pitch};
  uint32_t offsets[4] = {0};
  uint32_t fb = 0;
  if (drmModeAddFB2(fd, width, height, DRM_FORMAT_ABGR8888, handles, pitches,
                    offsets, &fb, 0) != 0) {
    ALOGE("HY450 primary fill: AddFB2 %ux%u failed: %d", width, height, errno);
    return 0;
  }
  ALOGI("HY450 primary fill: transparent %ux%u framebuffer %u", width, height, fb);
  hy450_fill_fb_ = fb;
  hy450_fill_w_ = width;
  hy450_fill_h_ = height;
  return fb;
}

bool DrmAtomicStateManager::SetCompositionIfNeeded(const AtomicCommitArgs &args,
                                                   DrmAtomicRequest &request) {
"""), (
    """  // Disable all planes that were used in the previous commit which are no
  // longer being used.
  for (auto &plane : unused_planes) {""",
    """  /* HY450 primary fill: layers on planes, but none on the primary -> transparent primary (see Hy450PrimaryFill) */
  if (args.composition && !args.composition->plan.empty() && pipe_->primary_plane) {
    const bool primary_used = std::any_of(
        args.composition->plan.begin(), args.composition->plan.end(),
        [](const auto &j) { return j.plane->Get()->GetType() == DRM_PLANE_TYPE_PRIMARY; });
    if (!primary_used) {
      std::optional<IRect> rect = whole_display_rect_.i_rect;
      if (args.display_mode) {
        auto raw_mode = args.display_mode.value().GetRawMode();
        rect = IRect{0, 0, raw_mode.hdisplay, raw_mode.vdisplay};
      }
      const uint32_t w = rect ? static_cast<uint32_t>(rect->Width()) : 0;
      const uint32_t h = rect ? static_cast<uint32_t>(rect->Height()) : 0;
      const uint32_t fb = Hy450PrimaryFill(w, h);
      auto &primary = pipe_->primary_plane;
      const uint32_t crtc_id = pipe_->crtc->Get()->GetId();
      if (fb != 0 &&
          primary->Get()->AtomicSetFill(*request.property_set, fb, crtc_id, w, h) == 0) {
        request.new_frame_state.used_planes.emplace_back(primary);
        auto &v = unused_planes;
        v.erase(std::remove(v.begin(), v.end(), primary), v.end());
        request.RecordPropertyUpdate(primary->Get()->GetCrtcProperty(), crtc_id);
        request.RecordPropertyUpdate(primary->Get()->GetFbProperty(), fb);
      }
    }
  }

  // Disable all planes that were used in the previous commit which are no
  // longer being used.
  for (auto &plane : unused_planes) {""")])

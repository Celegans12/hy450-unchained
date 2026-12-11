#!/bin/bash
# HDMI direct path: write patches/0054 from the edited drm_hwcomposer tree against the pristine copies that were
# saved before 01_composer_edit.py ran (~/hdmi-direct-orig), then check it the way 161 does (reverse --check).
set -e
T=~/aosp17/external/drm_hwcomposer
O=~/hdmi-direct-orig
P=<project>/mods/android-hy450/patches/0054-drm_hwcomposer-hdmi-ring-layer-on-the-video-plane.patch
FILES="drm/DrmAtomicStateManager.h drm/DrmAtomicStateManager.cpp bufferinfo/BufferInfo.h bufferinfo/BufferInfoMapperMetadata.cpp drm/DrmPlane.h drm/DrmPlane.cpp compositor/GenericCompositionPlanner.h compositor/GenericCompositionPlanner.cpp"
{
cat <<'EOF'
From: hy450-unchained
Subject: [PATCH] drm_hwcomposer: HDMI ring layer on the H713 video plane (hdmi-ring)

HDMI direct path: the HY450Hdmi app posts one NV16 buffer of the capture ring's size with the vendor usage bit
GRALLOC_USAGE_PRIVATE_3 (kHy450HdmiRingUsage) and draws nothing per frame. Such a buffer is the ring stand-in:
its framebuffer gets the ring's pitch (ALIGN(width, 16), the AFBD driver's ring rule; Arm gralloc pads to 128),
only a plane with the "hdmi-ring" property takes it, and that plane is committed with hdmi-ring = 1 (every
other commit and every disable sets 0). The planner never flattens a scene with the ring layer and keeps it out
of the client range; vendor.hwc.hdmi_ring reports on / refused / off so the app can fall back to its GPU path.

Revision 2 (device test 2026-12-11): the AFBD driver is a simple-KMS pipe and refuses a commit without its primary
plane ("primary plane missing"), so a frame whose only layer sits on the video plane (the ring layer, or V8 video
with nothing over it) failed and the ring layer was reported refused. Such commits now keep the primary on with a
transparent all-zero ABGR8888 dumb buffer at the top of its zpos range (created once, reused).

---
EOF
for f in $FILES; do
  diff -u --label a/$f --label b/$f $O/$f $T/$f || true
done
} > $P
echo "wrote $P ($(wc -l < $P) lines)"
git -C $T apply --reverse --check $P && echo "reverse check: clean (161 will report: already applied)"

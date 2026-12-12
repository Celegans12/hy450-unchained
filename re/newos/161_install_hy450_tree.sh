#!/bin/bash
# Put the HY450 pieces into the AOSP 17 tree (run only when no AOSP build is running):
#   device/magcubic/hy450          <- mods/android-hy450/device/magcubic/hy450
#   device/magcubic/hy450-kernel   <- ~/build/h713/hy450-kernel (160_stage_kernel.sh)
#   external/mesa3d-rpi            <- combined Pi + Panfrost Android.bp/meson_generated (159); originals kept in
#                                     ~/build/h713/mesa3d-rpi-orig (restore = copy them back)
set -e
A=~/aosp17; H=~/build/h713; P=<project>/mods/android-hy450
pgrep -f "soong_ui|ninja .*aosp17|out/soong" >/dev/null && { echo "an AOSP build is running - not touching the tree"; exit 1; }

mkdir -p $A/device/magcubic
# Build-2 features still being developed by parallel sessions (2026-12-07) live in their own folders of the device
# tree; they join the AOSP tree only once integrated (remove the folder from HY450_PENDING then).
HY450_PENDING=${HY450_PENDING-}   # build 2 features integrated 2026-12-07 (keystone picture audio); list new work here
EXCL=(); for d in $HY450_PENDING; do EXCL+=(--exclude "/$d/"); done
rsync -a --delete "${EXCL[@]}" $P/device/magcubic/hy450/ $A/device/magcubic/hy450/
rsync -a --delete $H/hy450-kernel/ $A/device/magcubic/hy450-kernel/
# Mali product: board dir (separate out/), vendor package + the locally prepared blob (166, never published)
rsync -a --delete $P/device/magcubic/hy450m/ $A/device/magcubic/hy450m/
# Windows line endings break sh scripts on the device (hy450_defaults.sh never ran on 2e/3d, found 2026-12-12):
# strip CRs from every script and init rc in the synced device trees
find $A/device/magcubic/hy450 $A/device/magcubic/hy450m -type f \( -name '*.sh' -o -name '*.rc' \) \
  -exec grep -l $'\r' {} + 2>/dev/null | while read -r f; do sed -i 's/\r$//' "$f"; echo "161: CRLF -> LF $f"; done
mkdir -p $A/vendor/magcubic/hy450-mali
rsync -a --delete --exclude libGLES_mali.so $P/vendor-mali/ $A/vendor/magcubic/hy450-mali/
if [ -f $H/mali-vendor/libGLES_mali.so ]; then
  cp $H/mali-vendor/libGLES_mali.so $A/vendor/magcubic/hy450-mali/
else
  echo "no $H/mali-vendor/libGLES_mali.so (run re/newos/166): the Mali product will not build"
fi
echo "device: $(find $A/device/magcubic -type f | wc -l) files"

M=$A/external/mesa3d-rpi; G=$H/n2s-aosp/external/mesa3d-rpi
if [ ! -d $H/mesa3d-rpi-orig ]; then
  mkdir -p $H/mesa3d-rpi-orig
  cp -a $M/Android.bp $M/meson_generated $H/mesa3d-rpi-orig/
  echo "originals saved to $H/mesa3d-rpi-orig"
fi
rm -rf $M/meson_generated
cp -a $G/Android.bp $G/meson_generated $M/
echo "mesa3d-rpi: $(wc -l < $M/Android.bp) lines, panfrost refs $(grep -c panfrost $M/Android.bp)"
# the source tree must be the one the files were generated from
diff -rq --exclude=.git --exclude=Android.bp --exclude=meson_generated --exclude=subprojects $G $M | head -5 || true
# our AOSP framework patches (mods/android-hy450/patches/NNNN-<project>-*.patch, project = path with '-' for '/'
# up to the first '-' after it is not reliable, so each patch names its repository in the map below)
declare -A REPO=( [0001]=frameworks/native [0002]=external/drm_hwcomposer [0003]=external/ffmpeg [0004]=external/ffmpeg_codec2 [0005]=external/libudev-zero [0006]=vendor/arm/wsialloc [0007]=vendor/arm/wsialloc [0008]=frameworks/av [0009]=external/ffmpeg_codec2 [0010]=vendor/arm/wsialloc [0020]=frameworks/native [0021]=frameworks/native [0022]=frameworks/native [0030]=external/drm_hwcomposer [0031]=external/drm_hwcomposer [0032]=external/drm_hwcomposer [0040]=external/ffmpeg [0041]=external/ffmpeg_codec2 [0042]=external/ffmpeg_codec2 [0043]=external/ffmpeg_codec2 [0044]=external/ffmpeg_codec2 [0045]=external/ffmpeg [0046]=external/ffmpeg [0047]=external/ffmpeg_codec2 [0048]=external/ffmpeg [0049]=external/ffmpeg_codec2 [0050]=device/brcm/rpi5 [0051]=device/brcm/rpi5 [0052]=device/brcm/rpi5 [0053]=external/ffmpeg_codec2 [0054]=external/drm_hwcomposer [0055]=external/ffmpeg [0056]=external/ffmpeg_codec2 [0057]=packages/apps/TvSettings [0058]=external/ffmpeg [0059]=external/ffmpeg_codec2 [0060]=packages/apps/TvSettings )
shopt -s nullglob
for p in <project>/mods/android-hy450/patches/*.patch; do
  n=$(basename $p | cut -c1-4); r=${REPO[$n]}
  # unmapped = a build-2 patch still in development (keystone 0020-29, PQ 0030-39, AV1 0040-49, audio 0050-59):
  # skipped until it is integrated and given a repository here
  [ -n "$r" ] || { echo "patch $(basename $p): not mapped yet - skipped"; continue; }
  if git -C $A/$r apply --reverse --check $p 2>/dev/null; then echo "patch $(basename $p): already applied"
  else git -C $A/$r apply $p && echo "patch $(basename $p): applied"; fi
done

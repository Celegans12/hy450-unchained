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
rsync -a --delete $P/device/magcubic/hy450/ $A/device/magcubic/hy450/
rsync -a --delete $H/hy450-kernel/ $A/device/magcubic/hy450-kernel/
# Mali product: board dir (separate out/), vendor package + the locally prepared blob (166, never published)
rsync -a --delete $P/device/magcubic/hy450m/ $A/device/magcubic/hy450m/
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

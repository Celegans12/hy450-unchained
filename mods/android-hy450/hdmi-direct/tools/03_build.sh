#!/bin/bash
# HDMI direct path: build only the changed modules (no image). Usage: 03_build.sh [module...]
# Default: the composer service and the HDMI app. Log: ~/aosp17/build-hdmi-direct.log
cd ~/aosp17
MODS=${*:-"android.hardware.composer.hwc3-service.drm HY450Hdmi"}
P=${PRODUCT:-aosp_hy450_tv_mali}
L=~/aosp17/build-hdmi-direct.log
echo "== build $MODS start $(date)" > $L
S=$(mktemp); touch $S
source build/envsetup.sh >> $L 2>&1
lunch $P-cp2a-userdebug >> $L 2>&1 || { echo "== lunch failed" >> $L; tail -20 $L; exit 1; }
start=$(date +%s)
m $MODS -j10 >> $L 2>&1
rc=$?
echo "== build exit $rc after $(( $(date +%s)-start )) s $(date)" >> $L
OUT=$(get_build_var PRODUCT_OUT)
echo "PRODUCT_OUT=$OUT" >> $L
find $OUT \( -name android.hardware.composer.hwc3-service.drm -o -name HY450Hdmi.apk \) -newer $S 2>/dev/null | \
  grep -v /symbols/ | while read f; do sha256sum $f; ls -la $f; done >> $L
rm -f $S
tail -30 $L
exit $rc

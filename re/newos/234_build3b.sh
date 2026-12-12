#!/bin/bash
# build 3b (2026-12-12 night) = build 3 + round 2: preloaded-classes rule moved to the top product (it lost in 3),
# projection init rc copied, hy450_removed_packages (P18: fingerprint.virtual + cts shim APEX, TvFeedbackConsent),
# TvSettings power off (0060), SurfaceFlinger projection mirror fallback (0022) + HY450Keystone applyMirror.
# Kernel unchanged (build 3's). 161 -> Kati stamps -> 162 -> 163 -> 195. Chain ramdisk + payload: 232-style root step.
N=<project>/re/newos
L=~/build/h713/build3b-$(date +%Y%m%d-%H%M).log
{
echo "== start $(date)"
sed -i 's/\r$//' $N/161_install_hy450_tree.sh $N/162_aosp_build_hy450.sh $N/163_make_usb_image.sh $N/195_verify_mali_image.sh
bash $N/161_install_hy450_tree.sh 2>&1 | tail -12; echo "161 rc=${PIPESTATUS[0]}"
rm -f ~/aosp17/out/.kati_stamp-aosp_hy450_tv_mali*
# build 3c: files of modules no longer installed stay in the staging dir and would still go into the image
# (build 3b: P18's APEXes and TvFeedbackConsent). Remove them; a module that is still installed comes back.
O=~/aosp17/out/target/product/hy450m
rm -rf $O/system/system_ext/apex/com.android.hardware.biometrics.fingerprint.virtual.apex \
  $O/system/apex/com.android.apex.cts.shim.apex $O/system/system_ext/priv-app/TvFeedbackConsent \
  $O/system/system_ext/etc/permissions/privapp-permissions-com.android.tv.feedbackconsent.xml \
  $O/system/system_ext/etc/sysconfig/config-com.android.tv.feedbackconsent.xml
# fingerprint per build day (default BUILD_NUMBER eng.<user> never changes: a kept /data reuses its package cache)
export BUILD_NUMBER=${BUILD_NUMBER:-eng.user.$(date +%Y%m%d)}; echo "BUILD_NUMBER=$BUILD_NUMBER"
cd ~/aosp17 && (source build/envsetup.sh >/dev/null 2>&1; lunch aosp_hy450_tv_mali-cp2a-userdebug >/dev/null 2>&1; get_build_var PRODUCT_COPY_FILES | tr ' ' '\n' | grep preloaded-classes)
cd ~
PRODUCT=aosp_hy450_tv_mali bash $N/162_aosp_build_hy450.sh 2>&1 | tail -3; echo "162 rc=${PIPESTATUS[0]}"
A=~/aosp17/out/target/product/hy450m O=~/build/h713/hy450m-usb.img bash $N/163_make_usb_image.sh 2>&1 | tail -2; echo "163 rc=${PIPESTATUS[0]}"
cd ~/build/h713 && sha256sum hy450m-usb.img | tee hy450m-usb.img.sha256
bash $N/195_verify_mali_image.sh 2>&1 | grep -E "FAIL|errors|OK.*(0060|projection)" | head -20
echo "== end $(date)"
} > $L 2>&1

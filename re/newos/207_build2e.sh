#!/bin/bash
# build 2e (2026-12-11): the install build = 2d + kernel 0920 (chroma gain for the HDMI ring) + 0921 (panel VTotal
# matched to the HDMI source), composer 0054 rev 2 + HY450Hdmi direct mode rev 2, Google apps without the EXCLUDE
# list (185), bootlog size cap, fstab/preinit for both boot disks (stick / eMMC, chosen by the cmdline).
# 185 (gapps) -> 34 (regenerate 0900) -> Kati stamps deleted -> 182 (kernel, modules, AOSP Mali, image)
# -> 195 (image checker) -> images/hy450m-usb-build2e-<sha8>.img.gz. Chain images: 191 afterwards.
# Writes no device.
N=<project>/re/newos
Z=<project>/downloads/gapps/MindTheGapps-17.0.0-arm64-ATV-full-20261128_211947.zip
L=~/build/h713/build2e-$(date +%Y%m%d-%H%M).log
{
echo "== start $(date)"
sed -i 's/\r$//' $N/34_addboard.sh $N/182_build_mali.sh $N/161_install_hy450_tree.sh $N/176_rebuild_for_android_kernel.sh \
  $N/151_build_android_kernel.sh $N/160_stage_kernel.sh $N/162_aosp_build_hy450.sh $N/163_make_usb_image.sh \
  $N/185_gapps_atv.sh $N/195_verify_mali_image.sh
echo "== 185 gapps"
bash $N/185_gapps_atv.sh $Z 2>&1 | tail -12
bash $N/34_addboard.sh && grep -c "fel-mode-magic" ~/build/h713/mainline/patches/kernel/0900-arm64-dts-h713-add-the-hy450-board-dts.patch
# Kati trap (2d): after .mk changes Kati may reuse stale makefile output - force it
rm -f ~/aosp17/out/.kati_stamp-aosp_hy450_tv_mali*
bash $N/182_build_mali.sh
echo "== 182 rc=$?"
ls -la --time-style=+%m-%d_%H:%M ~/aosp17/out/build-aosp_hy450_tv_mali.ninja
bash $N/195_verify_mali_image.sh
cd ~/build/h713 && S=$(cut -c1-8 hy450m-usb.img.sha256) && I=<project>/images &&
  mv $I/hy450m-usb.img.gz $I/hy450m-usb-build2e-$S.img.gz &&
  sed "s/hy450m-usb.img/hy450m-usb-build2e-$S.img/" hy450m-usb.img.sha256 > $I/hy450m-usb-build2e-$S.img.sha256 &&
  rm -f $I/hy450m-usb.img.sha256 && ls -la $I/hy450m-usb-build2e-$S.*
echo "== end $(date)"
} > $L 2>&1
echo $L

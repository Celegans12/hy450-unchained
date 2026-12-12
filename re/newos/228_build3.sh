#!/bin/bash
# build 3 (2026-12-12 night): the first update of the eMMC install. Kernel series up to 0941 (VE 600 MHz, tiled +
# AFBC recon, MPEG-4, projection sysfs, AFBC capture + display), Android patches 0055-0059 (MPEG-4 hwaccel, TvSettings
# projection entry, AFBC zero-copy), device dir P1-P24 (cpusets, no camera, boot animation, prefetch, governor,
# preloaded-classes). Same chain as 207 minus 185 (gapps already regenerated for P6):
# 34 -> Kati stamps deleted -> 182 (kernel, modules, 161 tree sync + patches, AOSP Mali, USB image) -> 195.
# Writes no device.
N=<project>/re/newos
L=~/build/h713/build3-$(date +%Y%m%d-%H%M).log
{
echo "== start $(date)"
sed -i 's/\r$//' $N/34_addboard.sh $N/182_build_mali.sh $N/161_install_hy450_tree.sh $N/176_rebuild_for_android_kernel.sh \
  $N/151_build_android_kernel.sh $N/160_stage_kernel.sh $N/162_aosp_build_hy450.sh $N/163_make_usb_image.sh \
  $N/195_verify_mali_image.sh
bash $N/34_addboard.sh && grep -c "fel-mode-magic" ~/build/h713/mainline/patches/kernel/0900-arm64-dts-h713-add-the-hy450-board-dts.patch
rm -f ~/aosp17/out/.kati_stamp-aosp_hy450_tv_mali*
bash $N/182_build_mali.sh
echo "== 182 rc=$?"
ls -la --time-style=+%m-%d_%H:%M ~/aosp17/out/build-aosp_hy450_tv_mali.ninja
bash $N/195_verify_mali_image.sh
cd ~/build/h713 && S=$(cut -c1-8 hy450m-usb.img.sha256) && I=<project>/images &&
  mv $I/hy450m-usb.img.gz $I/hy450m-usb-build3-$S.img.gz &&
  sed "s/hy450m-usb.img/hy450m-usb-build3-$S.img/" hy450m-usb.img.sha256 > $I/hy450m-usb-build3-$S.img.sha256 &&
  rm -f $I/hy450m-usb.img.sha256 && ls -la $I/hy450m-usb-build3-$S.*
echo "== end $(date)"
} > $L 2>&1
echo $L

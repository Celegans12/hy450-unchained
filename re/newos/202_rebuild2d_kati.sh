#!/bin/bash
# build 2d, second pass (2026-12-08): the first pass reused stale Kati output (out/build-aosp_hy450_tv_mali.ninja from
# 2026-12-07 14:25: BoardConfig cmdline still with cpuidle.off=1, device.mk overlay prop missing). Force Kati to
# re-read the makefiles, then the Android build, the stick image and the checker again.
N=<project>/re/newos
L=~/build/h713/build2d-kati-$(date +%Y%m%d-%H%M).log
{
echo "== start $(date)"
rm -f ~/aosp17/out/.kati_stamp-aosp_hy450_tv_mali ~/aosp17/out/.kati_stamp-aosp_hy450_tv_mali-package
PRODUCT=aosp_hy450_tv_mali bash $N/162_aosp_build_hy450.sh 2>&1 | tail -3
echo "== 162 done"
ls -la --time-style=+%m-%d_%H:%M ~/aosp17/out/build-aosp_hy450_tv_mali.ninja
grep -c "cpuidle.off=1" ~/aosp17/out/build-aosp_hy450_tv_mali.ninja
A=~/aosp17/out/target/product/hy450m O=~/build/h713/hy450m-usb.img bash $N/163_make_usb_image.sh 2>&1 | tail -2
sha256sum ~/build/h713/hy450m-usb.img
bash $N/195_verify_mali_image.sh
echo "== end $(date)"
} > $L 2>&1
echo $L

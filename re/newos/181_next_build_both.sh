#!/bin/bash
# The next build, both images from the same sources (checklist: wiki/own-os-next-build.md):
#   180: kernel (android fragment) -> option check -> modules + kbase + stage + install (161) -> AOSP Panfrost
#        (aosp_hy450_tv) -> images/hy450-usb.img.gz
#   then the Mali product (aosp_hy450_tv_mali, out/.../hy450m) on the same kernel and modules
#        -> images/hy450m-usb.img.gz
# NINJA_ARGS="-k 0": a failing module does not stop the rest, so one run shows every error.
set -o pipefail
export NINJA_ARGS="${NINJA_ARGS:--k 0}"
N=<project>/re/newos
bash $N/180_rebuild_android_all.sh || { echo "STOP: Panfrost chain failed"; exit 1; }
echo "== AOSP Mali"
PRODUCT=aosp_hy450_tv_mali bash $N/162_aosp_build_hy450.sh 2>&1 | tail -3 ||
  { echo "STOP: Mali AOSP build failed (see ~/aosp17/build-aosp_hy450_tv_mali.log)"; exit 1; }
echo "== Mali image"
A=~/aosp17/out/target/product/hy450m O=~/build/h713/hy450m-usb.img bash $N/163_make_usb_image.sh 2>&1 | tail -2 ||
  { echo "STOP: Mali image failed"; exit 1; }
cd ~/build/h713 && sha256sum hy450m-usb.img | tee hy450m-usb.img.sha256 &&
  gzip -1 -c hy450m-usb.img > <project>/images/hy450m-usb.img.gz &&
  cp hy450m-usb.img.sha256 <project>/images/
ls -la <project>/images

#!/bin/bash
# The Mali image alone (decided 2026-12-06: build the closed-driver image first; Panfrost + the comparison once
# that image runs without kinks). Same chain as 180, for aosp_hy450_tv_mali (out/target/product/hy450m):
#   kernel (151, android fragment) -> option check -> modules + kbase + stage + install (176, also syncs mods into
#   the AOSP tree via 161) -> AOSP Mali (162) -> images/hy450m-usb.img.gz
# NINJA_ARGS="-k 0": a failing module does not stop the rest, so one run shows every error.
set -o pipefail
export NINJA_ARGS="${NINJA_ARGS:--k 0}"
J=${JOBS:-10}
N=<project>/re/newos
echo "== kernel"; JOBS=$J bash $N/151_build_android_kernel.sh 2>&1 | tail -4
T=""; for t in $(ls -dt ~/build/h713/mainline/build/linux-6.18.38-*/); do
  grep -q '^CONFIG_ANDROID_BINDER_IPC=y' $t/.config && grep -q '^CONFIG_EXT4_FS_SECURITY=y' $t/.config && { T=$t; break; }; done
echo "tree $(basename $T)"
F=~/build/h713/mainline/patches/kernel/board/android.config
[ -f $T/arch/arm64/boot/Image ] && [ $T/arch/arm64/boot/Image -nt $F ] || { echo "STOP: kernel not built from the current fragment"; exit 1; }
echo "== requested GKI options that did NOT land in .config:"
tr -d '\r' < $N/149_android_gki_userspace.config | grep -E '^CONFIG_' | while IFS== read -r s v; do
  have=$(grep -E "^$s=" $T/.config | cut -d= -f2-); [ "$have" = "$v" ] || echo "  $s want=$v have=${have:-unset}"; done
echo "== modules + stage + install"; JOBS=$J bash $N/176_rebuild_for_android_kernel.sh > /tmp/176.log 2>&1
grep -E "rc=|errors|vermagic|kernel tree" /tmp/176.log | head
grep -qE "(aic8800|kbase|stage|install) rc=[1-9]" /tmp/176.log && { echo "STOP: a module/stage step failed (see /tmp/176.log)"; exit 1; }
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

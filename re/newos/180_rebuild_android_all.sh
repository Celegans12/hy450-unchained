#!/bin/bash
# Full rebuild after an Android kernel fragment change: kernel (151) -> check the requested GKI options really
# landed -> out-of-tree modules + stage + install (176) -> AOSP (162) -> stick image (163) -> gzip for Windows.
set -o pipefail
J=${JOBS:-10}
echo "== kernel"; JOBS=$J bash <project>/re/newos/151_build_android_kernel.sh 2>&1 | tail -4
T=""; for t in $(ls -dt ~/build/h713/mainline/build/linux-6.18.38-*/); do
  grep -q '^CONFIG_ANDROID_BINDER_IPC=y' $t/.config && grep -q '^CONFIG_EXT4_FS_SECURITY=y' $t/.config && { T=$t; break; }; done
echo "tree $(basename $T)"
F=~/build/h713/mainline/patches/kernel/board/android.config
[ -f $T/arch/arm64/boot/Image ] && [ $T/arch/arm64/boot/Image -nt $F ] || { echo "STOP: kernel not built from the current fragment"; exit 1; }
echo "== requested GKI options that did NOT land in .config:"
tr -d '\r' < <project>/re/newos/149_android_gki_userspace.config | grep -E '^CONFIG_' | while IFS== read -r s v; do
  have=$(grep -E "^$s=" $T/.config | cut -d= -f2-); [ "$have" = "$v" ] || echo "  $s want=$v have=${have:-unset}"; done
echo "== modules + stage + install"; JOBS=$J bash <project>/re/newos/176_rebuild_for_android_kernel.sh > /tmp/176.log 2>&1
grep -E "rc=|errors|vermagic|kernel tree" /tmp/176.log | head
grep -qE "(aic8800|kbase|stage|install) rc=[1-9]" /tmp/176.log && { echo "STOP: a module/stage step failed (see /tmp/176.log)"; exit 1; }
echo "== AOSP"; bash <project>/re/newos/162_aosp_build_hy450.sh 2>&1 | tail -3 || { echo "STOP: AOSP build failed (see ~/aosp17/build-aosp_hy450_tv.log)"; exit 1; }
echo "== image"; bash <project>/re/newos/163_make_usb_image.sh 2>&1 | tail -2
cd ~/build/h713 && sha256sum hy450-usb.img | tee hy450-usb.img.sha256 && gzip -1 -c hy450-usb.img > <project>/images/hy450-usb.img.gz && cp hy450-usb.img.sha256 <project>/images/
ls -la <project>/images

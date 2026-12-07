#!/bin/bash
# Build the chain-load boot image (design A1, wiki/own-os-emmc-install.md) from the staged kernel and an AOSP out
# dir, for a no-write test with stock's fastboot: on stock `adb reboot bootloader`, then `fastboot boot <out>`.
# Same ramdisk as the FEL boot (175: Android ramdisk + /hy450 preinit, busybox, display modules) and the USB-host
# DTB, so Android still runs from the stick; a quiet command line (no kernel text on the panel).
#   P=~/aosp17/out/target/product/hy450m OUT=~/build/h713/hy450-chain.img bash 191_make_chain_image.sh
# Writes only OUT and its work dir; touches no device. 2026-12-07, untested on hardware.
set -euo pipefail
B=~/build/h713; S=$B/hy450-kernel
P=${P:-$HOME/aosp17/out/target/product/hy450m}
OUT=${OUT:-$B/hy450-chain.img}
W=$B/chain-work; rm -rf $W; mkdir -p $W/rd/hy450
grep -q '^CONFIG_EXT4_FS_SECURITY=y' $S/config-6.18.38-android || { echo "no staged Android kernel in $S"; exit 1; }
MR=$S/modules
(cd $W/rd && zcat $P/ramdisk.img | cpio -id --quiet)
install -m 0755 $B/ramtest/dl/x/usr/bin/busybox $W/rd/hy450/busybox
install -m 0755 <project>/mods/mainline-hy450/usbhost/preinit $W/rd/hy450/preinit
install -m 0755 $B/android-fel/tools/hy450log $W/rd/hy450/hy450log
sed -i 's/\r$//' $W/rd/hy450/preinit
for m in hy310-cpu-comm sun50i-h713-mips sun50i-h713-afbd; do cp $(find $MR -name "$m.ko" | head -1) $W/rd/hy450/; done
(cd $W/rd && find . | LC_ALL=C sort | cpio -o -H newc --owner=0:0 --quiet | gzip -9n) > $W/ramdisk.img
# 160 stages the USB-host DTB under the board name (the stick is on the OTG port in host mode)
cp $S/dtb/sun50i-h713-hy450.dtb $W/base.dtb
CMDLINE=$(cat $P/cmdline 2>/dev/null || true)
[ -n "$CMDLINE" ] || CMDLINE=$(~/aosp17/out/host/linux-x86/bin/unpack_bootimg --boot_img $P/boot.img --out $W/unpack 2>/dev/null | sed -n 's/^command line args: //p')
[ -n "$CMDLINE" ] || { echo "no cmdline"; exit 1; }
# as 175 minus the on-screen console and the debug log level (UART console kept for debugging)
echo "$CMDLINE clk_ignore_unused pd_ignore_unused cma=256M rdinit=/hy450/preinit panic=0 androidboot.init_fatal_panic=true loglevel=3 quiet" > $W/cmdline
bash <project>/mods/emmc-install/mkimage-hy450-chain.sh $S/Image $W/base.dtb $W/ramdisk.img $W/cmdline "$OUT"
sha256sum "$OUT" | tee "$OUT.sha256"

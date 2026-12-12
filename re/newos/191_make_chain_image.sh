#!/bin/bash
# Chain-load images (design A1, wiki/own-os-emmc-install.md) from the staged kernel and the AOSP out dir.
# Rev 2 (build 2e, 2026-12-11): one ramdisk (Android ramdisk + /hy450 preinit, busybox, hy450log, display
# modules, as 175 builds it), the USB-host DTB, five images that differ only in format and kernel cmdline:
#   chain-usb.img           fastboot boot (stock `adb reboot bootloader`), Android from the stick, verbose like the
#                           FEL boots (console=tty0, loglevel 7): the no-write rehearsal
#   chain-usb-noidle.img    chain-usb with cpuidle.off=1: the fallback if CPU idle hangs on stock's BL31 (the
#                           cmdline is baked into the DTB; stock's fastboot cannot add arguments)
#   chain-usb-quiet.img     the same, quiet (no console on the panel, no fbdev client): shows whether stock's logo
#                           stays until the boot animation, still without any write
#   chain-emmc-fastboot.img fastboot boot, Android from the eMMC: the test after the partition writes and BEFORE
#                           the boot slot is written (stock still boots if it fails)
#   chain-emmc.img          the uImage for the active slot's boot partition (installed boot), quiet
# Mode switch on the cmdline: hy450.root=usb|emmc (preinit), androidboot.boot_devices (USB list from boot.img) or,
# for the eMMC, androidboot.boot_devices=soc/4022000.mmc + androidboot.boot_part_uuid=<hy450_boot's GUID in the
# planned GPT> (init then takes exactly the eMMC holding that partition as the boot device, strict mode: a stick
# with hy450_* names gets no by-name links). Quiet = loglevel=3 quiet drm_client_lib.active= (no fbdev client, so
# fbcon never takes the panel; the afbd driver leaves the firmware's picture alone until the composer commits).
#   P=~/aosp17/out/target/product/hy450m bash 191_make_chain_image.sh      (as root: the ramdisk has device nodes;
#   run as: wsl -u root env HOME=~ bash 191_make_chain_image.sh)
# Writes only ~/build/h713/emmc-plan/chain-*.img (+ .sha256, .layout) and its work dir; touches no device.
set -euo pipefail
B=$HOME/build/h713; S=$B/hy450-kernel
P=${P:-$HOME/aosp17/out/target/product/hy450m}
OUTD=${OUTD:-$B/emmc-plan}
GPT=${GPT:-$OUTD/gpt-primary-planned.bin}
N=<project>/re/newos
MK=<project>/mods/emmc-install/mkimage-hy450-chain.sh
W=$B/chain-work; rm -rf $W; mkdir -p $W/rd/hy450 $OUTD
grep -q '^CONFIG_EXT4_FS_SECURITY=y' $S/config-6.18.38-android || { echo "no staged Android kernel in $S"; exit 1; }
MR=$S/modules
(cd $W/rd && zcat $P/ramdisk.img | cpio -id --quiet)
install -m 0755 $B/ramtest/dl/x/usr/bin/busybox $W/rd/hy450/busybox
install -m 0755 <project>/mods/mainline-hy450/usbhost/preinit $W/rd/hy450/preinit
# one-shot updater (2026-12-12): runs only on the try-once update boot (hy450.update=1), see the script header
install -m 0755 <project>/mods/mainline-hy450/usbhost/hy450update $W/rd/hy450/hy450update
install -m 0755 $B/android-fel/tools/hy450log $W/rd/hy450/hy450log
# the NDK build carries its debug info (9 MB): strip the copy (fastboot boot takes at most 32 MiB in all)
$HOME/aosp17/prebuilts/clang/host/linux-x86/clang-r596125/bin/llvm-strip $W/rd/hy450/hy450log
# CRNG seed helper (2026-12-12, mods/mainline-hy450/usbhost/hy450seed.c): static, no libc
$HOME/aosp17/prebuilts/clang/host/linux-x86/clang-r596125/bin/clang --target=aarch64-linux-gnu -O2 -static -nostdlib \
	-ffreestanding -fno-stack-protector -fno-builtin -fuse-ld=lld -Wl,-e,_start -s \
	-o $W/rd/hy450/hy450seed <project>/mods/mainline-hy450/usbhost/hy450seed.c
chmod 0755 $W/rd/hy450/hy450seed
sed -i 's/\r$//' $W/rd/hy450/preinit $W/rd/hy450/hy450update
for m in hy310-cpu-comm sun50i-h713-mips sun50i-h713-afbd; do cp $(find $MR -name "$m.ko" | head -1) $W/rd/hy450/; done
(cd $W/rd && find . | LC_ALL=C sort | cpio -o -H newc --owner=0:0 --quiet | gzip -9n) > $W/ramdisk.img
# 160 stages the USB-host DTB under the board name (USB0 in host mode: the stick, and USB devices after install)
cp $S/dtb/sun50i-h713-hy450.dtb $W/base.dtb
BASE=$(cat $P/cmdline 2>/dev/null || true)
[ -n "$BASE" ] || BASE=$(~/aosp17/out/host/linux-x86/bin/unpack_bootimg --boot_img $P/boot.img --out $W/unpack 2>/dev/null | sed -n 's/^command line args: //p')
[ -n "$BASE" ] || { echo "no cmdline"; exit 1; }
echo "$BASE" | grep -q "androidboot.boot_devices=soc/4101000.usb" || { echo "boot.img cmdline without the USB boot_devices"; exit 1; }
UUID=$(python3 $N/gpt_part_uuid.py $GPT hy450_boot | cut -d' ' -f1)
echo "$UUID" | grep -qE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' || { echo "no hy450_boot GUID in $GPT"; exit 1; }
COMMON="rdinit=/hy450/preinit panic=0 androidboot.init_fatal_panic=true"
VERBOSE="console=tty0 printk.devkmsg=on loglevel=7 log_buf_len=4M"
QUIET="loglevel=3 quiet drm_client_lib.active="
EMMC=$(echo "$BASE" | sed "s#androidboot.boot_devices=[^ ]*#androidboot.boot_devices=soc/4022000.mmc androidboot.boot_part_uuid=$UUID#")
echo "$BASE $COMMON hy450.root=usb $VERBOSE" > $W/cmdline-usb
echo "$BASE $COMMON hy450.root=usb $VERBOSE cpuidle.off=1" > $W/cmdline-usb-noidle
echo "$BASE $COMMON hy450.root=usb $QUIET"   > $W/cmdline-usb-quiet
echo "$EMMC $COMMON hy450.root=emmc $QUIET"  > $W/cmdline-emmc
for v in "usb fastboot usb" "usb-noidle fastboot usb-noidle" "usb-quiet fastboot usb-quiet" "emmc-fastboot fastboot emmc" "emmc emmc emmc"; do
  set -- $v
  echo "== chain-$1.img ($2 format, cmdline $3)"
  bash $MK $S/Image $W/base.dtb $W/ramdisk.img $W/cmdline-$3 $OUTD/chain-$1.img $2
  (cd $OUTD && sha256sum chain-$1.img | tee chain-$1.img.sha256)
done
# the eMMC images name hy450_boot's GUID: the GPT the installer writes must be this one
echo "hy450_boot GUID $UUID (from $GPT, sha256 $(sha256sum $GPT | cut -c1-16))" | tee $OUTD/chain-emmc.uuid

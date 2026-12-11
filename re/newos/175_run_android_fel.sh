#!/bin/bash
# Android 17 with kernel/DTB/ramdisk loaded over FEL (RAM), system/vendor/userdata from the USB stick in the one
# USB-A socket. Run as root in WSL with the FEL device attached. Nothing is written to the eMMC.
#   U-Boot (test role, bootcmd "source 0x43100000") -> display on -> lamp blinks once = swap cable for stick
#   -> 45 s -> booti with the Android cmdline + console=tty0 panic=10 (kernel text on the panel; a panic
#   reboots into stock). DTB = sun50i-h713-hy450-usbhost (USB0 dr_mode host).
set -euo pipefail
EXTRA=${EXTRA:-}   # extra kernel arguments for one run, e.g. EXTRA=drm.debug=0x06
B=~/build/h713
# the Android kernel tree: the newest one built with the android fragment (it has the AOSP TV symbols and,
# since 2026-12-05, ext4 security xattrs); kernel Image and display modules come from it, not from the AOSP out/
# KTREE=<hash prefix> picks a tree by hash instead of the newest (the stick's vendor modules must match it: build 1 =
# 3e185913, build 2 = b881ff77; booting build 2's kernel with build 1 on the stick hung, 2026-12-07)
K=""
for t in $(ls -dt $B/mainline/build/linux-6.18.38-${KTREE:-}*/); do
  grep -q '^CONFIG_EXT4_FS_SECURITY=y' $t/.config 2>/dev/null && grep -q '^CONFIG_ANDROID_BINDER_IPC=y' $t/.config && { K=$t; break; }
done
if [ -n "$K" ]; then
  H=$(basename $K | sed 's/linux-6.18.38-//'); MR=$B/mainline/build/modroot.${H:0:8}/lib/modules/6.18.38
  KIMG=${K}arch/arm64/boot/Image; echo "kernel tree: $(basename $K)"
else
  # no build tree (deleted to save space): use the kernel staged by 160 for the AOSP build - the same Image and
  # modules that are in boot.img/vendor.img
  S=$B/hy450-kernel
  grep -q '^CONFIG_EXT4_FS_SECURITY=y' $S/config-6.18.38-android || { echo "no Android kernel (run 180)"; exit 1; }
  KIMG=$S/Image; MR=$S/modules; echo "kernel: staged copy $S ($(date -r $S/Image +%F_%H:%M))"
fi
W=$B/android-fel; mkdir -p $W
U=$B/mainline/build/uboot-hy450-test/u-boot-sunxi-with-spl.bin
# UBOOT_OVERRIDE=<path>: a test build of the FEL U-Boot (it carries BL31, e.g. a BL31 under test), this boot only
[ -n "${UBOOT_OVERRIDE:-}" ] && { U=$UBOOT_OVERRIDE; echo "U-Boot/BL31: $U (override)"; }
F=$B/ramtest/out/sunxi-fel
MKIMAGE=$B/mainline/build/uboot-hy450-test/tools/mkimage
# P: the AOSP product out dir (Mali image: P=~/aosp17/out/target/product/hy450m)
P=${P:-~/aosp17/out/target/product/hy450m}   # Panfrost output (product hy450) deleted 2026-12-08; Mali is the image
# KIMG_OVERRIDE=<path>: another kernel Image built from the same tree (same modules), for this boot only
[ -n "${KIMG_OVERRIDE:-}" ] && { KIMG=$KIMG_OVERRIDE; echo "kernel Image: $KIMG (override)"; }
cp $KIMG $W/Image
# ramdisk = Android's ramdisk + /hy450 (pre-init, busybox, display modules): rdinit=/hy450/preinit brings up the
# panel before Android's first stage, so its messages reach the screen (mods/mainline-hy450/usbhost/preinit)
rm -rf $W/rd && mkdir -p $W/rd/hy450 && (cd $W/rd && zcat $P/ramdisk.img | cpio -id --quiet)
install -m 0755 $B/ramtest/dl/x/usr/bin/busybox $W/rd/hy450/busybox
install -m 0755 <project>/mods/mainline-hy450/usbhost/preinit $W/rd/hy450/preinit
install -m 0755 $W/tools/hy450log $W/rd/hy450/hy450log   # NDK static build of mods/mainline-hy450/usbhost/hy450log.c
sed -i 's/
$//' $W/rd/hy450/preinit
for m in hy310-cpu-comm sun50i-h713-mips sun50i-h713-afbd; do cp $(find $MR -name "$m.ko" | head -1) $W/rd/hy450/; done
# AFBD_KO=<path>: a test build of the display driver for this boot only (preinit loads it before Android, whose
# own copy on the stick is then a no-op); must be built against the same kernel tree (vermagic/modversions)
if [ -n "${AFBD_KO:-}" ]; then
  [ "$(modinfo -F vermagic $AFBD_KO)" = "$(modinfo -F vermagic $W/rd/hy450/sun50i-h713-afbd.ko)" ] || { echo "AFBD_KO vermagic differs"; exit 1; }
  cp $AFBD_KO $W/rd/hy450/sun50i-h713-afbd.ko; echo "display driver: $AFBD_KO (test build)"
fi
(cd $W/rd && find . | LC_ALL=C sort | cpio -o -H newc --owner=0:0 --quiet | gzip -9n) > $W/ramdisk.img
if [ -n "$K" ]; then
D=${K}arch/arm64/boot/dts/allwinner
cp <project>/mods/mainline-hy450/usbhost/sun50i-h713-hy450-usbhost.dts $W/
# BOARD_DTS=1: take the board dts from mods/ (current source) instead of the kernel tree's copy, to test DT
# changes without a kernel rebuild (the tree's dtsi and bindings still come from K)
rm -f $W/sun50i-h713-hy450.dts
[ "${BOARD_DTS:-0}" = 1 ] && cp <project>/mods/mainline-hy450/arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts $W/ && echo "board dts: mods/ (current source)"
cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I $W -I $D -I ${K}scripts/dtc/include-prefixes $W/sun50i-h713-hy450-usbhost.dts \
	| ${K}scripts/dtc/dtc -I dts -O dtb -q -o $W/hy450-usbhost.dtb -
else
# 160 stages the usbhost DTB under the board name
cp $S/dtb/sun50i-h713-hy450.dtb $W/hy450-usbhost.dtb
fi
# RAMP=<uV/us>: vdd-cpu regulator-ramp-delay for this boot only (2026-12-07 freeze theory: stock uses 25, our DT
# 2500, so up-steps of the CPU clock wait ~4 ms instead of ~40 us for the PWM-filtered voltage).
if [ -n "${RAMP:-}" ]; then
  fdtput -t u $W/hy450-usbhost.dtb /regulator-vdd-cpu regulator-ramp-delay $RAMP
  echo "vdd-cpu ramp delay: $(fdtget $W/hy450-usbhost.dtb /regulator-vdd-cpu regulator-ramp-delay) uV/us"
fi
CMDLINE=$(cat $P/cmdline 2>/dev/null || true)
[ -n "$CMDLINE" ] || CMDLINE=$(~/aosp17/out/host/linux-x86/bin/unpack_bootimg --boot_img $P/boot.img --out $W/unpack 2>/dev/null | sed -n 's/^command line args: //p')
[ -n "$CMDLINE" ] || { echo "no cmdline"; exit 1; }
# CPUIDLE=1: this boot without cpuidle.off=1 (CPU idle states on; they hung the kernel on 2026-12-06 with the
# mainline vdd-cpu ramp delay - retest together with RAMP=25 / BOARD_DTS=1)
[ "${CPUIDLE:-0}" = 1 ] && CMDLINE=$(echo "$CMDLINE" | sed 's/ *cpuidle.off=1//') && echo "cpuidle: on for this boot"
RSZ=$(stat -c %s $W/ramdisk.img); KSZ=$(stat -c %s $W/Image)
[ $((0x40080000 + KSZ + 0x800000)) -lt $((0x43100000)) ] || { echo "kernel too big"; exit 1; }
cat > $W/boot.cmd <<EOC
echo "HY450: Android, kernel/DTB/ramdisk in RAM over FEL, system from the USB stick"
gpio clear PB5; sleep 1; gpio set PB5; sleep 2
h713_disp init 0x30 logo
gpio clear PB5; sleep 2; gpio set PB5
echo "HY450: swap now: unplug the USB cable, plug in the stick (${SWAP_WAIT:-45} s)"
sleep ${SWAP_WAIT:-45}
setenv bootargs "$CMDLINE console=tty0 clk_ignore_unused pd_ignore_unused cma=256M rdinit=/hy450/preinit panic=0 androidboot.init_fatal_panic=true printk.devkmsg=on loglevel=7 log_buf_len=4M${EXTRA:+ $EXTRA}"
booti 0x40080000 0x4FF00000:0x$(printf %x $RSZ) 0x4FA00000
echo "HY450: booti failed; powering off"
sleep 5
poweroff
EOC
$MKIMAGE -A arm64 -O linux -T script -C none -n "hy450 android fel" -d $W/boot.cmd $W/boot.scr >/dev/null
echo "cmdline: $CMDLINE"
[ "${DRY:-0}" = 1 ] && { ls -la $W; exit 0; }
strings $U | grep '^bootcmd=source 0x43100000' >/dev/null || { echo "test U-Boot without the fixed bootcmd (run 171)"; exit 1; }
$F -l | grep -q H713 || { echo "no FEL device: projector in FEL and attached to WSL?"; exit 1; }
$F -p uboot $U \
	write 0x40080000 $W/Image \
	write 0x4FA00000 $W/hy450-usbhost.dtb \
	write 0x4FF00000 $W/ramdisk.img \
	write 0x43100000 $W/boot.scr
echo "sent. Lamp blinks once -> unplug the USB cable, plug in the stick (${SWAP_WAIT:-45} s)."

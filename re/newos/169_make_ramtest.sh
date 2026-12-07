#!/bin/bash
# Assemble the cable-only RAM test for the HY450 (first boot over USB FEL, eMMC never written):
#   ~/build/h713/ramtest/out/{Image, sun50i-h713-hy450-ramtest.dtb, initramfs.cpio.gz, boot.scr, SHA256SUMS}
# Inputs: the ramtest kernel tree + modroot (re/newos/168), AIC8800 modules for it, the AIC8800D80 firmware
# staged by 160, Ubuntu's arm64 busybox-static (verified against the signed noble-updates index, see
# ~/build/h713/ramtest/dl), and mods/mainline-hy450/ramtest/{init, sun50i-h713-hy450-ramtest.dts, focus pattern}.
# Run re/newos/170_run_ramtest.sh to boot it.
set -euo pipefail
P=<project>/mods/mainline-hy450/ramtest
B=~/build/h713/mainline/build
W=~/build/h713/ramtest
O=$W/out
MKIMAGE=$B/uboot-hy450-test/tools/mkimage

# the ramtest kernel tree = the one whose .config has the gadget functions built in
K=""
for t in $B/linux-6.18.38-*/; do
	grep -q '^CONFIG_USB_CONFIGFS_NCM=y' $t/.config 2>/dev/null && grep -q '^CONFIG_U_SERIAL_CONSOLE=y' $t/.config && K=${t%/}
done
[ -n "$K" ] || { echo "no ramtest kernel tree (run 168 first)"; exit 1; }
H=${K##*-}; MR=$B/modroot.${H:0:8}
KV=$(cat $K/include/config/kernel.release)
echo "kernel tree $K ($KV), modroot $MR"
[ -d $MR/lib/modules/$KV ] || { echo "missing $MR/lib/modules/$KV"; exit 1; }

rm -rf $W/root $O; mkdir -p $W/root $O
R=$W/root
mkdir -p $R/bin $R/lib/modules/$KV $R/lib/firmware $R/etc $R/www
install -m 0755 $W/dl/x/usr/bin/busybox $R/bin/busybox
file $R/bin/busybox | grep -q 'ARM aarch64.*statically linked' || { echo "busybox is not a static arm64 binary"; exit 1; }
install -m 0755 $P/init $R/init
sed -i 's/\r$//' $R/init
cp $P/focus-1920x1080.raw.gz $R/

# modules: the whole module tree of this kernel (modprobe resolves dependencies), plus AIC8800 built for it
cp -a $MR/lib/modules/$KV/. $R/lib/modules/$KV/
AIC=$(ls -d $B/aic8800-*/ | head -1)
for m in aic8800_bsp aic8800_fdrv; do
	f=$(find $W/aic -name "$m.ko" 2>/dev/null | head -1)   # copied there by 168 (out/modules is shared with Android)
	[ -n "$f" ] || { echo "no $m.ko built after the ramtest kernel (run 168 to the end)"; exit 1; }
	[ "$(modinfo -F vermagic $f)" = "$(modinfo -F vermagic $(find $R/lib/modules -name panfrost.ko | head -1))" ] \
		|| { echo "$m vermagic mismatch"; exit 1; }
	mkdir -p $R/lib/modules/$KV/extra; cp $f $R/lib/modules/$KV/extra/
done
depmod -b $R $KV
cp -a ~/aosp17/device/magcubic/hy450-kernel/firmware/aic8800D80 $R/lib/firmware/
mkdir -p $R/lib/firmware/aic8800_fw/SDIO && ln -s ../../aic8800D80 $R/lib/firmware/aic8800_fw/SDIO/aic8800D80

(cd $R && find . | LC_ALL=C sort | cpio -o -H newc --owner=0:0 --quiet | gzip -9n) > $O/initramfs.cpio.gz

# kernel (uncompressed: booti takes it as is) and the DTB with USB0 as a device
cp $K/arch/arm64/boot/Image $O/Image
D=$K/arch/arm64/boot/dts/allwinner
mkdir -p $W/dts && cp $P/sun50i-h713-hy450-ramtest.dts $W/dts/
cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I $D -I $K/scripts/dtc/include-prefixes $W/dts/sun50i-h713-hy450-ramtest.dts \
	| $K/scripts/dtc/dtc -I dts -O dtb -q -o $O/sun50i-h713-hy450-ramtest.dtb -

# addresses (test U-Boot defaults): Image at kernel_addr_r 0x40080000, DTB at fdt_addr_r 0x4FA00000,
# initramfs at ramdisk_addr_r 0x4FF00000, this script at 0x43100000 (FEL, passed as fel_scriptaddr)
KSZ=$(stat -c %s $O/Image); RSZ=$(stat -c %s $O/initramfs.cpio.gz)
[ $((0x40080000 + KSZ + 0x800000)) -lt $((0x43100000)) ] || { echo "Image too big for 0x40080000..0x43100000"; exit 1; }
cat > $W/boot.cmd <<EOC
echo "HY450 RAM test (FEL): kernel, DTB and initramfs are already in RAM; the eMMC is not used"
gpio clear PB5; sleep 1; gpio set PB5; sleep 2
echo "HY450: starting the display (project 0x30 = the HY310 panel; reads the display firmware from the eMMC, writes nothing)"
h713_disp init 0x30 logo
gpio clear PB5; sleep 1; gpio set PB5; sleep 1; gpio clear PB5; sleep 1; gpio set PB5; sleep 2
setenv bootargs "console=ttyS0,115200 console=ttyGS0,115200 console=tty0 loglevel=6 rdinit=/init clk_ignore_unused pd_ignore_unused cma=128M panic=10"
gpio clear PB5; sleep 1; gpio set PB5; sleep 1; gpio clear PB5; sleep 1; gpio set PB5; sleep 1; gpio clear PB5; sleep 1; gpio set PB5
booti 0x40080000 0x4FF00000:0x$(printf %x $RSZ) 0x4FA00000
echo "HY450: booti failed; powering off instead of scanning the eMMC"
sleep 5
poweroff
while true; do sleep 60; done
EOC
$MKIMAGE -A arm64 -O linux -T script -C none -n "hy450 ramtest" -d $W/boot.cmd $O/boot.scr >/dev/null
cp $B/out/sunxi-fel $B/uboot-hy450-test/u-boot-sunxi-with-spl.bin $O/
(cd $O && sha256sum * > SHA256SUMS)
ls -la $O
echo "initramfs: $(du -sh $R | cut -f1) unpacked, $((RSZ/1024)) KiB packed"

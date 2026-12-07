#!/bin/bash
# HY450 RAM test, debug variant without a UART: the FEL-debug U-Boot (171, role hy450fel) + the RAM test
# files from 169, with a boot script that stops in fastboot before booti.
#   On the PC (WSL, U-Boot's gadget 1f3a:1010 attached by usbipd):
#     fastboot oem console        U-Boot's recorded console so far (DRAM size, errors)
#     fastboot oem run:<command>  run one U-Boot command
#     fastboot continue           leave fastboot; the script goes on to booti (else: power off)
# RAM only; the eMMC is never written (no env there, fastboot flash compiled out). Run as root in WSL.
set -euo pipefail
O=~/build/h713/ramtest/out
U=~/build/h713/mainline/build/uboot-hy450-fel/u-boot-sunxi-with-spl.bin
MKIMAGE=~/build/h713/mainline/build/uboot-hy450-test/tools/mkimage
cd $O
sha256sum -c --quiet SHA256SUMS
RSZ=$(stat -c %s initramfs.cpio.gz)
cat > boot-debug.cmd <<EOC
echo "HY450 FEL debug: fastboot on the USB-A cable; 'fastboot continue' boots the RAM test"
# Lamp blink codes (PB5 switches lamp + fan): 1 = the script runs, 2 = before 'usb start',
# 3 = 'usb start' returned, just before fastboot. Each blink: 2 s off, 2 s on.
gpio clear PB5; sleep 2; gpio set PB5; sleep 4
bdinfo
gpio clear PB5; sleep 2; gpio set PB5; sleep 2; gpio clear PB5; sleep 2; gpio set PB5; sleep 4
usb start
gpio clear PB5; sleep 2; gpio set PB5; sleep 2; gpio clear PB5; sleep 2; gpio set PB5; sleep 2; gpio clear PB5; sleep 2; gpio set PB5
fastboot usb 0
echo "HY450: fastboot left, booting the RAM test"
setenv bootargs "console=ttyS0,115200 console=ttyGS0,115200 console=tty0 loglevel=6 rdinit=/init clk_ignore_unused pd_ignore_unused cma=128M panic=10"
booti 0x40080000 0x4FF00000:0x$(printf %x $RSZ) 0x4FA00000
echo "HY450: booti failed; powering off instead of scanning the eMMC"
sleep 5
poweroff
EOC
$MKIMAGE -A arm64 -O linux -T script -C none -n "hy450 fel debug" -d boot-debug.cmd boot-debug.scr >/dev/null
./sunxi-fel -l | grep -q H713 || { echo "no FEL device: projector in FEL and attached to WSL?"; exit 1; }
./sunxi-fel -p uboot $U \
	write 0x40080000 Image \
	write 0x4FA00000 sun50i-h713-hy450-ramtest.dtb \
	write 0x4FF00000 initramfs.cpio.gz \
	write 0x43100000 boot-debug.scr
echo "sent; U-Boot should appear as fastboot 1f3a:1010 on the cable in a few seconds"

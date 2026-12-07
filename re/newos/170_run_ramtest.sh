#!/bin/bash
# Boot the HY450 RAM test over USB FEL (made by 169). Run in WSL with the projector's FEL device
# (1f3a:efe8) attached to WSL by usbipd-win. Writes RAM only; the eMMC is not touched.
#
# Get the projector into FEL: from the running stock system `adb reboot efex` (or the pinhole near HDMI
# while powering on). Then on Windows: usbipd list -> busid of 1f3a:efe8 -> usbipd attach --wsl --busid X.
#
# After U-Boot starts, the FEL device disappears and the test system comes back on the same cable as a
# new USB device ("HY450 RAM test", 1d6b:0104): Windows binds it itself (network 10.45.0.x + COM port), so
# detach nothing; http://10.45.0.1/ shows the report. If it is still attached to WSL, it appears as usb0 there.
set -euo pipefail
O=~/build/h713/ramtest/out
cd $O
sha256sum -c --quiet SHA256SUMS
F="./sunxi-fel"
$F -l | grep -q . || { echo "no FEL device: is the projector in FEL and attached to WSL (usbipd attach)?"; exit 1; }
$F -l
$F -v -p uboot u-boot-sunxi-with-spl.bin \
	write 0x40080000 Image \
	write 0x4FA00000 sun50i-h713-hy450-ramtest.dtb \
	write 0x4FF00000 initramfs.cpio.gz \
	write 0x43100000 boot.scr
# no read-back: FEL reads through usbipd fail (ERROR -11 on 17 MB, then the FEL session hangs; 2026-12-05)
echo "sent; U-Boot boots the test now. Watch the projected image; on the PC: http://10.45.0.1/ in about 30 s"

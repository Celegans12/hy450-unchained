#!/bin/bash
# Boot Android 17 from the USB stick over FEL on the one-socket HY450 (run as root in WSL, FEL device attached):
# loads the test U-Boot (bootcmd "source 0x43100000") + hy450-usb-wait.scr (165 WAIT=1). Then, when the lamp
# blinks once: unplug the cable, plug in the stick. Nothing is written to the eMMC.
# STICK=mali uses the closed-driver image's script name only for the log; both images use the same script.
set -euo pipefail
B=~/build/h713
U=$B/mainline/build/uboot-hy450-test/u-boot-sunxi-with-spl.bin
S=$B/hy450-usb-wait.scr
F=$B/ramtest/out/sunxi-fel
strings $U | grep '^bootcmd=source 0x43100000' >/dev/null || { echo "test U-Boot without the fixed bootcmd (run 171)"; exit 1; }
$F -l | grep -q H713 || { echo "no FEL device: projector in FEL and attached to WSL?"; exit 1; }
$F -p uboot $U write 0x43100000 $S
echo "sent. Lamp blinks once -> unplug the USB cable, plug in the stick (45 s). Android should boot from it."

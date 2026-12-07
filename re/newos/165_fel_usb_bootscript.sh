#!/bin/bash
# Make the U-Boot boot script for the first Android boots over USB FEL: ~/build/h713/hy450-usb.scr
#
# Why a script: our U-Boot's boot order is "fel mmc_auto usb0 ...". When U-Boot is started over FEL together
# with a script, the "fel" entry runs that script first. This script boots the USB stick's extlinux.conf
# (made by 163) and, if no stick is found, powers off instead of returning, so U-Boot never goes on to scan
# the stock eMMC (whose FAT partitions it would otherwise probe, with UEFI variable file storage built in).
#
# Use (user step, projector in FEL mode, stick written with hy450-usb.img):
#   sunxi-fel -v -p uboot u-boot-sunxi-with-spl-hy450test.bin write 0x43100000 hy450-usb.scr
# sunxi-fel recognises the script image and passes its address to U-Boot as fel_scriptaddr.
# Address check: kernel_addr_r 0x40080000 + 21 MB Image ends near 0x41500000, below 0x43100000.
set -euo pipefail
O=${O:-~/build/h713/hy450-usb.scr}
MKIMAGE=${MKIMAGE:-~/build/h713/mainline/build/uboot-hy450-test/tools/mkimage}
T=$(mktemp -d); trap 'rm -rf $T' EXIT
cat > $T/boot.cmd <<'EOC'
echo "HY450: Android from the USB stick (FEL script; the eMMC is not scanned)"
# start the display before Linux (afbd needs it; proven in RAM test run 2, 2026-12-05)
h713_disp init 0x30 logo
usb start
for d in 0 1 2 3; do
  if test -e usb ${d}:1 /extlinux/extlinux.conf; then
    echo "HY450: extlinux.conf on usb ${d}:1"
    sysboot usb ${d}:1 any ${scriptaddr} /extlinux/extlinux.conf
  fi
done
@WAIT@
echo "HY450: no bootable stick found (or boot failed); powering off instead of scanning the eMMC"
sleep 5
poweroff
while true; do sleep 60; done
EOC
# WAIT=1: the HY450 has ONE USB-A socket (USB0), for the FEL cable and the stick in turn (2026-12-05).
# The port's 5 V comes from the board switch PC2 (stock: regulator-fixed "usb1-vbus", gpio <&pio 2 2 0>,
# active-high; measured high on stock). U-Boot leaves PC2 alone, so the script:
#   display on -> lamp blinks ONCE = "unplug the cable, plug in the stick" -> 45 s -> PC2 high (5 V on,
#   only after the PC is gone, so two 5 V sources never meet) -> polls for the stick 5 min -> sysboot.
# The kernel does not know PC2 and leaves it as U-Boot set it.
if [ "${WAIT:-0}" = 1 ]; then
  O=${O%.scr}-wait.scr
  cat > $T/boot.cmd <<'EOC'
echo "HY450: Android from the USB stick, one shared socket (FEL script; the eMMC is not scanned)"
h713_disp init 0x30 logo
gpio clear PC2
gpio clear PB5; sleep 2; gpio set PB5
echo "HY450: swap now: unplug the USB cable, plug in the stick (45 s)"
sleep 45
gpio set PC2
sleep 1
usb start
@WAIT@
echo "HY450: no bootable stick found (or boot failed); powering off instead of scanning the eMMC"
gpio clear PC2
sleep 5
poweroff
while true; do sleep 60; done
EOC
  # Load kernel/DTB/ramdisk ourselves instead of sysboot, with the stick's own cmdline (read from the image)
  # plus console=tty0 (kernel text on the panel; Android's cmdline has only ttyS0) and panic=10 (a panic
  # reboots into stock = visible). Lamp codes: short 1 s off every 5 s = still searching; 2 blinks = stick
  # found; 3 blinks = files loaded, booti.
  IMG=${IMG:-~/build/h713/hy450-usb.img}
  PS=$(sfdisk -d $IMG | grep 'hy450_boot' | sed -E 's/.*start= *([0-9]+).*/\1/')
  dd if=$IMG of=$T/bootp.img bs=512 skip=$PS count=131072 status=none
  CMDLINE=$(debugfs -R "cat /extlinux/extlinux.conf" $T/bootp.img 2>/dev/null | sed -n 's/^ *append //p')
  [ -n "$CMDLINE" ] || { echo "no append line in the image's extlinux.conf"; exit 1; }
  W='echo "HY450: waiting up to 5 min for the stick"
for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60; do
  sleep 4
  usb reset
  for d in 0 1 2 3; do
    if test -e usb ${d}:1 /extlinux/extlinux.conf; then
      echo "HY450: stick on usb ${d}:1"
      gpio clear PB5; sleep 2; gpio set PB5; sleep 2; gpio clear PB5; sleep 2; gpio set PB5; sleep 2
      if load usb ${d}:1 ${kernel_addr_r} /Image && load usb ${d}:1 ${fdt_addr_r} /hy450.dtb && load usb ${d}:1 ${ramdisk_addr_r} /ramdisk.img; then
        setenv rdsize ${filesize}
        setenv bootargs "'"$CMDLINE"' console=tty0 panic=10 loglevel=7"
        gpio clear PB5; sleep 2; gpio set PB5; sleep 2; gpio clear PB5; sleep 2; gpio set PB5; sleep 2; gpio clear PB5; sleep 2; gpio set PB5
        booti ${kernel_addr_r} ${ramdisk_addr_r}:${rdsize} ${fdt_addr_r}
      fi
    fi
  done
  gpio clear PB5; sleep 1; gpio set PB5
done'
else
  W=''
fi
python3 -I -c 'import sys; p=sys.argv[1]; s=open(p).read().replace("@WAIT@", sys.argv[2]); open(p,"w").write(s)' $T/boot.cmd "$W"
$MKIMAGE -A arm64 -O linux -T script -C none -n "hy450 usb android" -d $T/boot.cmd $O
$MKIMAGE -l $O
sha256sum $O

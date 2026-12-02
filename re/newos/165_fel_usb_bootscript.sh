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
usb start
for d in 0 1 2 3; do
  if test -e usb ${d}:1 /extlinux/extlinux.conf; then
    echo "HY450: extlinux.conf on usb ${d}:1"
    sysboot usb ${d}:1 any ${scriptaddr} /extlinux/extlinux.conf
  fi
done
echo "HY450: no bootable stick found (or boot failed); powering off instead of scanning the eMMC"
sleep 5
poweroff
while true; do sleep 60; done
EOC
$MKIMAGE -A arm64 -O linux -T script -C none -n "hy450 usb android" -d $T/boot.cmd $O
$MKIMAGE -l $O
sha256sum $O

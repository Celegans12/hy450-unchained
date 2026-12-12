#!/bin/bash
# Payload for the one-shot update of the eMMC install (2026-12-12; updater: mods/mainline-hy450/usbhost/hy450update).
# From the freshly built USB image (~/build/h713/hy450m-usb.img, checked against its .sha256) and the chain work dir
# (191: kernel Image staged by 160, base DTB, ramdisk with preinit + hy450update):
#   hy450_system.gz / hy450_vendor.gz (+ raw sha), Image, hy450.dtb, ramdisk.img, bootlogo.bmp, UPDATE.SUMS,
#   update.scr (the try-once script: boots update/* with the installed quiet bootargs + hy450.update=1).
# Output: projector/images/update-<label>/ . Offline: writes no device.  LABEL=build3 bash 231_update_payload.sh
set -euo pipefail
R=<project>; B=~/build/h713; I=$B/hy450m-usb.img; CW=$B/chain-work
LABEL=${LABEL:-build3}; O=$R/images/update-$LABEL; W=$B/update-$LABEL
MK=$B/mainline/build/uboot-hy450-emmc/tools/mkimage
QS=$R/device-audit/emmc-install-20261211/route-b/quiet-gate/boot-quiet-try.cmd
[ "$(sha256sum < $I | cut -c1-64)" = "$(cut -c1-64 $I.sha256)" ] || { echo "image does not match its .sha256"; exit 1; }
[ "$(sha256sum < $CW/rd/hy450/hy450update | cut -c1-64)" = "$(tr -d '\r' < $R/mods/mainline-hy450/usbhost/hy450update | sha256sum | cut -c1-64)" ] \
  || { echo "chain-work ramdisk has no current hy450update: run 191 first"; exit 1; }
[ $CW/ramdisk.img -nt $I ] || { echo "chain-work ramdisk older than the image: run 191 after the build"; exit 1; }
cmp -s $CW/base.dtb $B/hy450-kernel/dtb/$(ls $B/hy450-kernel/dtb | grep hy450 | head -1) 2>/dev/null \
  && echo "base.dtb = staged hy450 dtb" || echo "note: base.dtb differs from the staged dtb (191 builds it from the stock-firmware DTB)"
rm -rf $W $O; mkdir -p $W $O
part() { sgdisk -p $I | awk -v n="$1" '$7==n {print $2, $3-$2+1}'; }
for n in hy450_system hy450_vendor; do
  read s c < <(part $n); echo "== $n start $s count $c ($((c / 2048)) MiB)"
  dd if=$I of=$W/$n.raw bs=512 skip=$s count=$c status=none
  head -c 1082 $W/$n.raw | tail -c 2 | od -An -tx1 | grep -q "53 ef" || { echo "$n not ext4"; exit 1; }
  e2fsck -fn $W/$n.raw > /dev/null 2>&1 && echo "   e2fsck clean" || { echo "   e2fsck reports problems"; exit 1; }
  gzip -1 -c $W/$n.raw > $O/$n.gz
done
# kernel modules on vendor must match the Image
KR=$(grep -a -m1 -oE "Linux version [^ ]+" $B/hy450-kernel/Image | head -c 200 | cut -d" " -f3 || true)
echo "kernel release $KR"
cp $B/hy450-kernel/Image $O/Image; cp $CW/base.dtb $O/hy450.dtb; cp $CW/ramdisk.img $O/ramdisk.img
cp $R/mods/android-hy450/device/magcubic/hy450/bootanimation/bootlogo.bmp $O/bootlogo.bmp
{
  for n in hy450_system hy450_vendor; do
    echo "$(sha256sum < $O/$n.gz | cut -c1-64) $(stat -c %s $O/$n.gz) $n.gz"
    echo "$(sha256sum < $W/$n.raw | cut -c1-64) $(stat -c %s $W/$n.raw) $n.raw"
  done
  for f in Image hy450.dtb ramdisk.img bootlogo.bmp; do echo "$(sha256sum < $O/$f | cut -c1-64) $(stat -c %s $O/$f) boot/$f"; done
} > $O/UPDATE.SUMS
# update.scr: the installed quiet bootargs (from the try-hook boot.cmd) + hy450.update=1, files from update/
BA=$(tr -d '\r' < $QS | sed -n 's/^setenv bootargs "\(.*\)"$/\1/p')
echo "$BA" | grep -q "hy450.root=emmc" || { echo "bootargs not found in $QS"; exit 1; }
NEWCL=$(sed 's/ loglevel=3 quiet drm_client_lib.active=$//' $CW/cmdline-emmc)
case "$BA" in "$NEWCL"*) echo "installed bootargs start with the new cmdline-emmc: OK" ;;
  *) echo "NOTE: new cmdline-emmc differs from the installed bootargs:"; echo "  new: $NEWCL"; echo "  installed: $BA" ;; esac
cat > $O/update.cmd <<EOC
echo "HY450 UPDATE $LABEL"
setenv bootargs "$BA hy450.update=1"
ext4load mmc 1:1 0x40080000 update/Image && ext4load mmc 1:1 0x4FA00000 update/hy450.dtb && ext4load mmc 1:1 0x4FF00000 update/ramdisk.img && booti 0x40080000 0x4FF00000:\${filesize} 0x4FA00000
echo "HY450 UPDATE $LABEL: load or booti failed, normal boot"
EOC
$MK -A arm64 -T script -C none -n "hy450 update" -d $O/update.cmd $O/update.scr >/dev/null
KSZ=$(stat -c %s $O/Image); [ $((0x40080000 + KSZ + 0x800000)) -lt $((0x43100000)) ] || { echo "kernel too big for 0x40080000"; exit 1; }
(cd $O && sha256sum hy450_system.gz hy450_vendor.gz Image hy450.dtb ramdisk.img bootlogo.bmp UPDATE.SUMS update.scr > SHA256SUMS)
echo "$KR" > $O/KERNEL_RELEASE
rm -rf $W
ls -la $O; cat $O/UPDATE.SUMS

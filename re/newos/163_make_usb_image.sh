#!/bin/bash
# Assemble the first-boot USB-stick image for aosp_hy450_tv as a FILE (never writes a disk):
#   GPT: hy450_boot (ext4, extlinux) | hy450_system | hy450_vendor | hy450_metadata (16M) | hy450_userdata (rest)
# Our U-Boot has USB storage + ext4 + distro_bootcmd but no Android boot-image support, so hy450_boot is an ext4
# filesystem with extlinux/extlinux.conf, Image, DTB and ramdisk, all unpacked from boot.img (same cmdline);
# distro_bootcmd falls back to partition 1 when no partition is marked bootable, and we mark it legacy-bootable.
# Partition names match fstab.hy450 (by-name links come from androidboot.boot_devices = the USB controllers).
# Output: ~/build/h713/hy450-usb.img (sparse file) + .sha256. Writing it to a stick is a separate, manual step
# done by the user after checking the target device; this script does not do it.
# Usage: 163_make_usb_image.sh [total size in MiB, default 6144]
set -euo pipefail
A=${A:-~/aosp17/out/target/product/hy450}
O=${O:-~/build/h713/hy450-usb.img}
TOTAL=${1:-6144}
for f in boot.img system.img vendor.img; do [ -f $A/$f ] || { echo "missing $A/$f (build first)"; exit 1; }; done

raw() {  # copy an image as raw ext4 (convert if sparse)
  if file -b "$1" | grep -qi "sparse"; then simg2img "$1" "$2"; else cp --sparse=always "$1" "$2"; fi
}
mib() { echo $(( ( $(stat -c %s "$1") + 1048575 ) / 1048576 )); }

T=$(mktemp -d); trap 'rm -rf $T' EXIT
raw $A/system.img $T/system.raw
raw $A/vendor.img $T/vendor.raw
SYS=$(mib $T/system.raw); VEN=$(mib $T/vendor.raw)
# boot.img -> extlinux tree
UNPACK=~/aosp17/out/host/linux-x86/bin/unpack_bootimg
$UNPACK --boot_img $A/boot.img --out $T/bootimg > $T/bootimg.txt
CMDLINE=$(sed -n "s/^command line args: //p" $T/bootimg.txt)
[ -n "$CMDLINE" ] || { echo "no cmdline in boot.img"; exit 1; }
mkdir -p $T/bootfs/extlinux
cp $T/bootimg/kernel $T/bootfs/Image
cp $T/bootimg/ramdisk $T/bootfs/ramdisk.img
cp $T/bootimg/dtb $T/bootfs/hy450.dtb
cat > $T/bootfs/extlinux/extlinux.conf <<EOC
default android
timeout 1
label android
  kernel /Image
  fdt /hy450.dtb
  initrd /ramdisk.img
  append $CMDLINE
EOC
echo "cmdline: $CMDLINE"; ls -la $T/bootfs
echo "system ${SYS} MiB, vendor ${VEN} MiB"
BOOT=$(( $(du -sm $T/bootfs | cut -f1) + 32 )); [ $BOOT -ge 64 ] || BOOT=64
USED=$((1 + BOOT + SYS + VEN + 16 + 1))
[ $TOTAL -gt $((USED + 512)) ] || { echo "total $TOTAL MiB too small (need > $((USED + 512)))"; exit 1; }

rm -f $O; truncate -s ${TOTAL}M $O
sgdisk -Z $O >/dev/null
sgdisk -a 2048 \
  -n 1:1M:+${BOOT}M     -c 1:hy450_boot \
  -n 2:0:+${SYS}M   -c 2:hy450_system \
  -n 3:0:+${VEN}M   -c 3:hy450_vendor \
  -n 4:0:+16M       -c 4:hy450_metadata \
  -n 5:0:0          -c 5:hy450_userdata \
  $O >/dev/null
sgdisk -p $O

put() {  # put <partition number> <file>
  local start; start=$(sgdisk -i $1 $O | awk '/First sector/ {print $3}')
  dd if="$2" of=$O bs=512 seek=$start conv=notrunc,sparse status=none
}
s1=$(sgdisk -i 1 $O | awk '/First sector/ {print $3}'); e1=$(sgdisk -i 1 $O | awk '/Last sector/ {print $3}')
mke2fs -q -t ext4 -L hy450_boot -b 4096 -d $T/bootfs $T/boot.raw $(( (e1 - s1 + 1) / 8 ))
put 1 $T/boot.raw; rm -f $T/boot.raw
sgdisk -A 1:set:2 $O >/dev/null   # legacy BIOS bootable: distro_bootcmd's -bootable list
put 2 $T/system.raw
put 3 $T/vendor.raw
# metadata and userdata: empty ext4 (fstab has `formattable`, but formatting here saves a first-boot step)
for p in 4:metadata 5:userdata; do
  n=${p%%:*}; l=${p#*:}
  s=$(sgdisk -i $n $O | awk '/First sector/ {print $3}'); e=$(sgdisk -i $n $O | awk '/Last sector/ {print $3}')
  mke2fs -q -t ext4 -L $l -b 4096 $T/$l.raw $(( (e - s + 1) / 8 ))
  put $n $T/$l.raw; rm -f $T/$l.raw
done

# check: every ext4 partition must carry the ext4 magic 0xEF53 (superblock at +1024, magic at +56)
for n in 1 2 3 4 5; do
  s=$(sgdisk -i $n $O | awk '/First sector/ {print $3}')
  m=$(od -An -tx1 -j $((s * 512 + 1080)) -N2 $O | tr -d ' ')
  v=$(dd if=$O bs=1 skip=$((s * 512 + 1144)) count=16 status=none | tr -d '\000')
  [ "$m" = "53ef" ] || { echo "part $n: no ext4 superblock"; exit 1; }
  echo "part $n: ext4 '$v'"
done

sha256sum $O > $O.sha256
ls -lsh $O; cat $O.sha256
echo "To write it later (user step, check the device name first!): sudo dd if=$O of=/dev/sdX bs=4M conv=fsync status=progress"

#!/bin/bash
# Update the Android image on the USB stick WITHOUT touching hy450_metadata / hy450_userdata (keeps the Google login,
# setup and installed apps; user decision 2026-12-07). Writes hy450_boot, hy450_system, hy450_vendor from a stick image
# and verifies each by sha256 read-back. Refuses if the stick's partition starts/sizes differ from the image's.
# Run in WSL as root with the stick attached (usbipd attach --wsl --busid <id>):
#   IMG=~/build/h713/hy450m-usb.img bash 190_update_stick_keep_data.sh
set -euo pipefail
IMG=${IMG:?image path (uncompressed .img)}
[ -f "$IMG" ] || { echo "no image $IMG"; exit 1; }
U=$(blkid -t PARTLABEL=hy450_userdata -o device | head -1)
[ -n "$U" ] || { echo "stick not found (no hy450_userdata partition)"; exit 1; }
DISK=/dev/$(lsblk -no PKNAME "$U")
echo "stick $DISK ($(lsblk -dno MODEL,SIZE $DISK | xargs))"
if lsblk -no MOUNTPOINT $DISK | grep -q .; then echo "a stick partition is mounted - unmount first"; exit 1; fi
geom() { sgdisk -p "$1" | awk -v n="$2" '$7==n {print $2, $3-$2+1}'; }   # start, size in sectors
for p in hy450_boot hy450_system hy450_vendor; do
  a=$(geom "$IMG" $p); b=$(geom $DISK $p)
  [ -n "$a" ] && [ "$a" = "$b" ] || { echo "layout differs for $p: image [$a] stick [$b] - needs a full write"; exit 1; }
done
echo "layout matches; writing boot/system/vendor (metadata + userdata untouched)"
for p in hy450_boot hy450_system hy450_vendor; do
  read s n < <(geom "$IMG" $p)
  dev=$(blkid -t PARTLABEL=$p -o device | grep "^$DISK" | head -1)
  want=$(dd if="$IMG" bs=1M iflag=skip_bytes,count_bytes skip=$((s*512)) count=$((n*512)) status=none | sha256sum | cut -c1-64)
  dd if="$IMG" of=$dev bs=4M iflag=skip_bytes,count_bytes skip=$((s*512)) count=$((n*512)) conv=fsync status=none
  sync; echo 3 > /proc/sys/vm/drop_caches
  got=$(dd if=$dev bs=4M iflag=count_bytes count=$((n*512)) status=none | sha256sum | cut -c1-64)
  [ "$want" = "$got" ] && echo "OK   $p $((n/2048)) MiB ${got:0:12}" || { echo "FAIL $p want ${want:0:12} got ${got:0:12}"; exit 1; }
done
echo "done: stick updated, login data kept"

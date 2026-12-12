#!/bin/bash
# Model test of the one-shot updater (mods/mainline-hy450/usbhost/hy450update, 2026-12-12) with the projector's
# ARM busybox (qemu binfmt) on a small loop-device MODEL of the route-B layout. Run in WSL as root. Touches no device.
# Cases: refused without UPDATE.SUMS / with a bad .gz / with an oversized image (nothing written each time), then a
# full update (partitions = new images, boot files renamed, .prev kept, result file DONE), then a rerun (refused: the
# update/ files were moved; partitions unchanged).
set -uo pipefail
R=<project>; BB=/root/bb/busybox; T=~/build/h713/update-model; FAILS=0
bad() { echo "!!!! $*"; FAILS=$((FAILS+1)); }
rm -rf $T; mkdir -p $T/mnt; M=$T/model.img; truncate -s 600M $M
sgdisk -o $M >/dev/null
sgdisk -n 1:2048:+40M -c 1:hy450_boot -n 2:0:+96M -c 2:hy450_system -n 3:0:+32M -c 3:hy450_vendor \
       -n 4:0:+16M -c 4:hy450_metadata -n 5:0:0 -c 5:hy450_userdata $M >/dev/null
L=$(losetup -fP --show $M); trap 'umount $T/mnt 2>/dev/null; losetup -d $L' EXIT; sleep 1
N=${L##*/}; echo "model on $L"
mkfs.ext4 -q ${L}p1; mkfs.ext4 -q ${L}p5
# old contents: random system/vendor, old boot files
head -c 96M /dev/urandom > ${L}p2; head -c 32M /dev/urandom > ${L}p3
mount ${L}p1 $T/mnt; mkdir -p $T/mnt/update $T/mnt/hy450-log
for f in Image hy450.dtb ramdisk.img; do echo "old $f" > $T/mnt/$f; done
umount $T/mnt
# new build: system 80 MiB (smaller than the partition), vendor 32 MiB
head -c 80M /dev/urandom > $T/hy450_system.raw; head -c 32M /dev/urandom > $T/hy450_vendor.raw
for f in Image hy450.dtb ramdisk.img bootlogo.bmp; do head -c 3M /dev/urandom > $T/$f; done
gzip -1 -k $T/hy450_system.raw $T/hy450_vendor.raw
mv $T/hy450_system.raw.gz $T/hy450_system.gz; mv $T/hy450_vendor.raw.gz $T/hy450_vendor.gz
sums() {
  for p in hy450_system hy450_vendor; do
    echo "$(sha256sum < $T/$p.gz | cut -c1-64) $(stat -c %s $T/$p.gz) $p.gz"
    echo "$(sha256sum < $T/$p.raw | cut -c1-64) $(stat -c %s $T/$p.raw) $p.raw"
  done
  for f in Image hy450.dtb ramdisk.img bootlogo.bmp; do echo "$(sha256sum < $T/$f | cut -c1-64) $(stat -c %s $T/$f) boot/$f"; done
}
stage() {  # $1 = SUMS file to use
  mount ${L}p5 $T/mnt; mkdir -p $T/mnt/local/tmp/hy450-update; U=$T/mnt/local/tmp/hy450-update
  cp $T/hy450_system.gz $T/hy450_vendor.gz $U/; rm -f $U/UPDATE.SUMS; [ -n "$1" ] && cp $1 $U/UPDATE.SUMS; umount $T/mnt
  mount ${L}p1 $T/mnt; cp $T/Image $T/hy450.dtb $T/ramdisk.img $T/bootlogo.bmp $T/mnt/update/; umount $T/mnt
}
run() { rm -rf $T/work; env -i PATH=/root/bb B=$BB DISKDIR=/sys/block/$N WORK=$T/work NODEV=1 $BB sh $R/mods/mainline-hy450/usbhost/hy450update; r=$?
  grep -q " $T/work" /proc/mounts && { bad "left mounted"; umount $T/work/data $T/work/boot 2>/dev/null; }; return $r; }
psha() { dd if=$1 bs=1M count=$2 status=none | sha256sum | cut -c1-64; }
S0=$(psha ${L}p2 96); V0=$(psha ${L}p3 32)
unchanged() { [ "$(psha ${L}p2 96)" = $S0 ] && [ "$(psha ${L}p3 32)" = $V0 ] && echo "   partitions unchanged" || bad "partitions changed on $1"; }
sums > $T/SUMS.good

echo "######## no UPDATE.SUMS"; stage ""; run; rc=$?; [ $rc = 2 ] && echo "   refused rc=2" || bad "rc=$rc"; unchanged nosums
echo "######## bad .gz sha"; sed '1s/^./0/' $T/SUMS.good > $T/SUMS.bad; stage $T/SUMS.bad; run; rc=$?
[ $rc = 2 ] && echo "   refused rc=2" || bad "rc=$rc"; unchanged badsha
echo "######## image bigger than its partition"; sed 's/ 33554432 hy450_vendor.raw/ 67108864 hy450_vendor.raw/' $T/SUMS.good > $T/SUMS.big
stage $T/SUMS.big; run; rc=$?; [ $rc = 2 ] && echo "   refused rc=2" || bad "rc=$rc"; unchanged big
mount ${L}p1 $T/mnt; cat $T/mnt/hy450-log/update-result.txt; for f in Image hy450.dtb ramdisk.img; do [ "$(cat $T/mnt/$f)" = "old $f" ] || bad "boot $f touched by a refusal"; done; umount $T/mnt

echo "######## full update"; stage $T/SUMS.good; time run; rc=$?; [ $rc = 0 ] && echo "   rc=0" || bad "rc=$rc"
[ "$(psha ${L}p2 80)" = "$(sha256sum < $T/hy450_system.raw | cut -c1-64)" ] && echo "   system = new image" || bad "system"
[ "$(psha ${L}p3 32)" = "$(sha256sum < $T/hy450_vendor.raw | cut -c1-64)" ] && echo "   vendor = new image" || bad "vendor"
mount ${L}p1 $T/mnt
for f in Image hy450.dtb ramdisk.img bootlogo.bmp; do cmp -s $T/$f $T/mnt/$f || bad "boot $f not new"; done
for f in Image hy450.dtb ramdisk.img; do [ "$(cat $T/mnt/$f.prev)" = "old $f" ] || bad "$f.prev"; done
[ -z "$(ls $T/mnt/update)" ] && echo "   update/ empty, .prev kept" || bad "update/ not empty"
cat $T/mnt/hy450-log/update-result.txt; grep -q ^DONE $T/mnt/hy450-log/update-result.txt || bad "result not DONE"
cat $T/mnt/hy450-log/update.log; umount $T/mnt
grep -q " $T/work" /proc/mounts && bad "left mounted"
S1=$(psha ${L}p2 96); V1=$(psha ${L}p3 32)
echo "######## rerun (update/ is empty now)"; run; rc=$?; [ $rc = 2 ] && echo "   refused rc=2" || bad "rc=$rc"
[ "$(psha ${L}p2 96)" = $S1 ] && [ "$(psha ${L}p3 32)" = $V1 ] && echo "   partitions unchanged" || bad "rerun wrote"
echo "######## FAILS=$FAILS"

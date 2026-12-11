#!/bin/bash
# Rehearsal of 215 (device install script) against a sparse MODEL of this projector's eMMC (2026-12-11), with the
# projector's own ARM busybox (qemu binfmt) as the only tool set and a local http server for the payloads.
# Model = stock GPT (stock-lba0-15 + stock tail), July boot0 at 0x2000, and backup-20261202 partition images at
# their real offsets. Run in WSL as root:  bash 217_emmc_model_test.sh [phases...]   (default: check gpt restore gpt data check)
set -euo pipefail
R=<project>; G=$R/device-audit/emmc-install-20261211; K=$R/backup-20261202
M=~/build/h713/emmc-plan/model-20261211.img; W=~/build/h713/emmc-plan/www-test; BB=/root/bb
rm -f $M; truncate -s 31474057216 $M
dd if=$G/stock-lba0-15.bin of=$M bs=512 seek=0 conv=notrunc status=none
dd if=$G/stock-tail-lba61472735-61472767.bin of=$M bs=512 seek=61472735 conv=notrunc status=none
dd if=$R/re/bootloader/work/fw/boot0_sdcard.fex of=$M bs=1024 seek=8 conv=notrunc status=none
for e in bootloader_a:73728 bootloader_b:139264 env_a:204800 env_b:205312 boot_a:205824 boot_b:336896 \
         vendor_boot_a:467968 vendor_boot_b:533504 misc:4793344 vbmeta_a:4826112 vbmeta_b:4826368 \
         dtbo_a:4924416 dtbo_b:4928512 Reserve0_a:5489664 Reserve0_b:5522432; do
  dd if=$K/${e%%:*}.img of=$M bs=512 seek=${e##*:} conv=notrunc status=none
done
# web root: payload + GPT files + MANIFEST (same layout 216 serves)
rm -rf $W; mkdir -p $W; P=~/build/h713/emmc-plan/payload
ln -s $P/*.gz $P/*.info $W/; cp $G/gpt-*.bin $G/stock-*.bin $W/
for n in hy450_boot hy450_system hy450_vendor hy450_metadata hy450_userdata; do cat $P/$n.info; done > $W/MANIFEST
cd $W; python3 -m http.server 8001 --bind 127.0.0.1 >/tmp/model-http.log 2>&1 & HP=$!
trap 'kill $HP 2>/dev/null; losetup -d $L 2>/dev/null || true' EXIT
L=$(losetup -fP --show $M); echo "model on $L"
cp $R/re/newos/215_emmc_install_device.sh /tmp/inst.sh; sed -i 's/\r$//' /tmp/inst.sh
for ph in ${@:-check gpt restore gpt data check}; do
  echo "######## $ph"
  env -i PATH=$BB DISK=$L URL=http://127.0.0.1:8001 $BB/sh /tmp/inst.sh $ph || { echo "######## phase $ph exited $?"; [ "${KEEP_GOING:-0}" = 1 ] || exit 1; }
done
echo "######## partitions now:"; lsblk -o NAME,SIZE,PARTLABEL $L | tail -8
for n in 27 28 29 30 31; do [ -b ${L}p$n ] && e2fsck -fn ${L}p$n 2>&1 | tail -1; done

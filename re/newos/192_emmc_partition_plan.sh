#!/bin/bash
# eMMC partition plan for installing our Android (wiki/own-os-emmc-install.md), as a DRY RUN on a model of the disk.
# Reads the verified backup (backup/emmc-head-2713MiB.img: GPT at the start; backup/gpt-backup-tail.bin: the
# backup GPT in the last 34 sectors), builds a sparse full-size disk model in a work dir, applies the plan to the
# MODEL with sgdisk and saves the new primary/backup GPT sectors for a later install (only with the user's OK).
# Writes nothing to any device and never modifies backup/. 2026-12-07.
#
# Plan: partitions 1-25 (stock, incl. boot_a for the chain-load) unchanged; UDISK (26) shrunk to UDISK_GIB so
# stock stays bootable as a fallback; behind it the stick's partition names, so fstab and images stay the same.
set -euo pipefail
BK=<project>/backup
W=${W:-$HOME/build/h713/emmc-plan}; mkdir -p $W
UDISK_GIB=${UDISK_GIB:-2}
SECTORS=$(( 61472734 + 34 ))          # last usable LBA 61472734 (stock GPT) + 33 backup sectors + 1
M=$W/emmc-model.img
rm -f $M; truncate -s $((SECTORS * 512)) $M
dd if=$BK/emmc-head-2713MiB.img of=$M bs=512 count=34 conv=notrunc status=none          # protective MBR + primary GPT
dd if=$BK/gpt-backup-tail.bin of=$M bs=512 seek=$((SECTORS - 34)) conv=notrunc status=none  # backup GPT
echo "== stock (from the backup)"
sgdisk -v $M | tail -2
sgdisk -p $M | tail -28 > $W/stock-table.txt; tail -5 $W/stock-table.txt
start=$(sgdisk -i 26 $M | awk '/First sector/ {print $3}')
[ "$(sgdisk -i 26 $M | awk -F"'" '/Partition name/ {print $2}')" = "UDISK" ] || { echo "partition 26 is not UDISK"; exit 1; }
guid26=$(sgdisk -i 26 $M | awk '/Partition unique GUID/ {print $4}')
code26=$(sgdisk -i 26 $M | awk '/Partition GUID code/ {print $4}')
# UDISK smaller, same start/GUID/type; then our partitions (sizes as on the stick, system with room to grow)
sgdisk -d 26 $M >/dev/null
sgdisk -n 26:$start:+${UDISK_GIB}G -t 26:$code26 -u 26:$guid26 -c 26:UDISK $M >/dev/null
# Stock's GPT holds only 26 entries (sectors 2-8) and stock boot0 starts at sector 16 (byte 0x2000, eGON.BT0);
# sectors 9-15 are zero in the backup. 56 entries = 14 sectors = sectors 2-15: the most that fits before boot0.
# A 128-entry table (sectors 2-33) would overwrite boot0.
sgdisk --resize-table=56 $M >/dev/null
tbl_end=$(sgdisk -p $M | awk '/Main partition table begins/ {print $NF}')
[ "$tbl_end" -le 15 ] || { echo "partition table would end at sector $tbl_end - overlaps boot0 at 16"; exit 1; }
cmp -s <(dd if=$M bs=512 skip=16 count=16 status=none) <(dd if=$BK/emmc-head-2713MiB.img bs=512 skip=16 count=16 status=none)   || { echo "boot0 area changed in the model"; exit 1; }
for spec in 27:+64M:hy450_boot 28:+4G:hy450_system 29:+512M:hy450_vendor 30:+16M:hy450_metadata 31:0:hy450_userdata; do
  IFS=: read -r n size name <<< "$spec"
  sgdisk -n $n:0:$size -t $n:8300 -c $n:$name $M >/dev/null    # one call each: "0" = first free sector after the last
done
# keep LBA 0-73727 (boot0, packages, secure storage) outside the usable range, as stock's GPT does
python3 <project>/re/newos/gpt_first_usable.py $M 73728
[ "$(sgdisk -p $M | awk '/First usable sector/ {gsub(",",""); print $5}')" = 73728 ] || { echo "first usable LBA not 73728"; exit 1; }
echo "== planned"
sgdisk -v $M | tail -2
sgdisk -p $M | tail -8 | tee $W/planned-table.txt
# the new GPT as raw sectors (primary: LBA 0-33, backup: the last 33 sectors + header), for the install step
dd if=$M of=$W/gpt-primary-planned.bin bs=512 count=16 status=none   # LBA 0-15 only: never past boot0
dd if=$M of=$W/gpt-backup-planned.bin bs=512 skip=$((SECTORS - 15)) count=15 status=none   # backup table (14) + header
sha256sum $W/gpt-*-planned.bin
echo "Only the model changed: $M (sparse). Partitions 1-25 identical: $(diff <(sgdisk -p $M | sed -n '/^ *1 /,/^ *25 /p') <(sed -n '/^ *1 /,/^ *25 /p' $W/stock-table.txt) >/dev/null && echo yes || echo NO)"

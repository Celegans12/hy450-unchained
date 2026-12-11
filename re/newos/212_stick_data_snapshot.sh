#!/bin/bash
# Read-only snapshot of the stick's hy450_metadata + hy450_userdata (the user's login, apps, settings) to the PC,
# as the source for the eMMC install (2026-12-11). Checks first (read-only e2fsck), then dd + sha256 of the
# partition and of the file. Run in WSL as root with the stick attached. Writes nothing to the stick.
set -euo pipefail
O=~/build/h713/emmc-plan/stick-data-$(date +%Y%m%d-%H%M)
D=""
for d in /dev/sd?; do [ "$(cat /sys/block/$(basename $d)/device/model 2>/dev/null | xargs)" = "PHILIPS" ] && D=$d; done
[ -n "$D" ] || { echo "no PHILIPS stick"; exit 1; }
lsblk -no MOUNTPOINT $D | grep -q . && { echo "stick partition mounted"; exit 1; }
mkdir -p $O
for p in hy450_metadata hy450_userdata; do
  dev=$(blkid -t PARTLABEL=$p -o device | grep "^$D" | head -1)
  echo "== $p = $dev"
  e2fsck -n $dev 2>&1 | tail -2
  dd if=$dev of=$O/$p.img bs=4M status=none
  a=$(sha256sum < $dev | cut -c1-64); b=$(sha256sum < $O/$p.img | cut -c1-64)
  [ "$a" = "$b" ] && echo "OK   $p $(du -h $O/$p.img | cut -f1) $a" || { echo "FAIL $p copy differs"; exit 1; }
  echo "$a  $p.img" >> $O/SHA256SUMS
done
echo "saved in $O"

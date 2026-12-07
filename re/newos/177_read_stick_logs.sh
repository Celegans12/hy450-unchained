#!/bin/bash
# Read the HY450 Android debug logs back from the USB stick (run as root in WSL, stick attached with usbipd).
# Finds the hy450_metadata / hy450_userdata partitions by GPT name, mounts them READ-ONLY, copies
# /hy450/* to the project's device-audit/android-<date-time>/, unmounts. Writes nothing to the stick.
set -euo pipefail
OUT=<project>/device-audit/android-$(date +%Y%m%d-%H%M)
mkdir -p $OUT
udevadm settle 2>/dev/null || true
for name in hy450_boot hy450_metadata hy450_userdata; do
	dev=$(blkid -t PARTLABEL=$name -o device | head -1)
	[ -n "$dev" ] || { echo "$name: not found"; continue; }
	m=$(mktemp -d)
	mount -o ro,noload $dev $m
	echo "== $name ($dev)"; ls -la $m/hy450 2>/dev/null || echo "  no hy450/ directory"
	[ -d $m/hy450 ] && cp -a $m/hy450 $OUT/${name#hy450_}
	[ -d $m/hy450-log ] && cp -a $m/hy450-log $OUT/${name#hy450_}-log
	ls -la $m | head -20 > $OUT/${name#hy450_}-root.txt
	umount $m; rmdir $m
done
chown -R 1000:1000 $OUT 2>/dev/null || true
echo "copied to $OUT"; ls -laR $OUT | head -30

#!/bin/bash
X=<project>/vendor-fw/hy450-androidpctv/extracted
P=<project>/backup/partitions
A=~/ota-work/apctv
for f in $A/boot_july_magisk31.img $X/vendor_boot.fex $A/vendor_boot_v3.img $X/dtbo.fex $P/env_a.img $P/Reserve0_a.img $A/bootloader_july.img; do
  echo "$(basename $f) $(sha256sum $f | cut -d' ' -f1) $(stat -c %s $f)"
done

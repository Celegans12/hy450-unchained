#!/bin/bash
# Stock U-Boot USB-stick auto-update: board-init hook 0x4a058f8c and script runner 0x4a058c00.
# Goal: list every call + string it uses, to see whether anything is written (env/flags/secure storage) before the script runs.
cd <project>/re/bootloader/work/items
for a in 0x4a058f8c 0x4a058c00; do
  echo "================ $a"
  r2 -q -e scr.color=0 -e asm.bytes=false -a arm -b 16 -m 0x4a000000 -c "s $a; af; pdf" boot_package_u-boot.bin 2>/dev/null \
    | grep -E "bl |blx |str|\"|; 0x" | grep -vE "^\s*;--" | cut -c1-150 | head -90
done

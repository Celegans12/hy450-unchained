#!/bin/bash
# BL31 handler for 0x8000ff04 (called at 0x48001f0c -> 0x48001b68), and the U-Boot predicate deciding the SMC path.
cd <project>/re/bootloader/work/items
echo "== BL31 0x48001b68"
r2 -q -e scr.color=0 -a arm -b 64 -m 0x48000000 -e asm.bytes=false -c 's 0x48001b20; pD 0x48' boot_package_monitor.bin
r2 -q -e scr.color=0 -a arm -b 64 -m 0x48000000 -e asm.bytes=false -c 's 0x48001b68; pD 0x90' boot_package_monitor.bin
echo "== U-Boot predicates 0x4a002640 / 0x4a0027ca"
r2 -q -e scr.color=0 -a arm -b 16 -m 0x4a000000 -e asm.bytes=false -c 's 0x4a002640; pD 0x40' boot_package_u-boot.bin
r2 -q -e scr.color=0 -a arm -b 16 -m 0x4a000000 -e asm.bytes=false -c 's 0x4a0027ca; pD 0x30' boot_package_u-boot.bin
echo "== U-Boot strings near arch checks"
strings -t x boot_package_u-boot.bin | grep -iE "arm64|aarch64|kernel is 64|64bit|is_64" | head

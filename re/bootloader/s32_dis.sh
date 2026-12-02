#!/bin/bash
# Disassemble BL31's arm_svc dispatcher around the 0x8000ff04/ff10 cases, and the U-Boot caller (Thumb).
cd <project>/re/bootloader/work/items
echo "== BL31 dispatcher 0x48001d60..0x48001f40"
r2 -q -a arm -b 64 -m 0x48000000 -e asm.lines=false -e asm.bytes=false -c 's 0x48001d60; pD 0x1e0' boot_package_monitor.bin 2>/dev/null
echo "== U-Boot around 0x4a001540 (Thumb)"
r2 -q -a arm -b 16 -m 0x4a000000 -e asm.lines=false -e asm.bytes=false -c 's 0x4a001540; pD 0xa0' boot_package_u-boot.bin 2>/dev/null

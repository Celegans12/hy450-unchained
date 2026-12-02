#!/bin/bash
# BL31 arm_svc dispatcher prologue: which SMC argument registers become x22 / x21 / w2.
cd <project>/re/bootloader/work/items
r2 -q -e scr.color=0 -a arm -b 64 -m 0x48000000 -e asm.bytes=false -c 's 0x48001bf8; pD 0xc8' boot_package_monitor.bin 2>/dev/null

#!/bin/bash
I=<project>/re/bootloader/work/items
O=<project>/re/secure
cd $O
which aarch64-linux-gnu-objdump or1k-elf-objdump or1k-linux-objdump 2>/dev/null
r2 -L 2>/dev/null | grep -i -E "or1k|arm" | head
r2 -q -a arm -b 64 -m 0x48000000 -c 'e asm.bytes=false; e scr.color=0; pD 0x1020c @ 0x48000000' $I/boot_package_monitor.bin > bl31.dis 2>/dev/null
wc -l bl31.dis
grep -n -E "movk.*0x8000|movz.*0x8000|0xc200|0x8200|0x8400|0xc400|0x8000ff|0x8000fe" bl31.dis | head -80

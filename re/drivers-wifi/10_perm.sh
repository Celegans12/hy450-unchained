#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
grep -E "WEXT|WIRELESS_EXT" <project>/re/kernel/july.config
echo "== rfkill power_state_store pre-capable"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/sunxi_rfkill.ko | sed -n '/^00001374/,/14[0-9a-f][0-9a-f]:/p' | head -30
echo "== rfkill funcs"; arm-linux-gnueabi-nm $M/sunxi_rfkill.ko | grep -iE "store|show" 
echo "== rfkill fn at 0xfec"; arm-linux-gnueabi-nm $M/sunxi_rfkill.ko | grep -iE " 00000fe|00001374"
echo "== fdrv do_ioctl full"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/aic8800_fdrv.ko | awk '/<rwnx_do_ioctl>:/,/^$/' | head -70
echo "== aic btlpm proc perms"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/aic8800_btlpm.ko | grep -B4 "proc_create" | grep -E "mov\s+r1|proc_create"

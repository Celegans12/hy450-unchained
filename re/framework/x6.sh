#!/bin/bash
# adbd: disassemble adbd_main region around ro.adb.secure / hotack.adb.root / service.adb.root
A=~/ota-work/julyx/apex/com.android.adbd/bin/adbd
pkill -f "r2 -q" 2>/dev/null
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.comments=true -c 'aa; s 0x79600; pd 330' $A 2>/dev/null | grep -vE "^\s*;\s*$"

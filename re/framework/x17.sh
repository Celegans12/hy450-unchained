#!/bin/bash
# init: who references "resetprop" and "/oem/customer.prop"
I=~/ota-work/julyx/native/bin_init
timeout 550 r2 -q -e scr.color=0 -e asm.bytes=false -c '
aa
aar
echo == resetprop
axt 0x0000f220
echo == customer
axt 0x00017bc6
' $I 2>/dev/null

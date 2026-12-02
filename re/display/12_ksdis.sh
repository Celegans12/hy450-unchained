#!/bin/bash
W=~/ota-work/re-display; cd $W
strings -n 3 libkeystone.so | sed -n '/layout(quads/,/^}/p' | head -40
strings -n 3 libkeystone.so | grep -A30 'layout(vertices' | head -40
OD=arm-linux-gnueabi-objdump
$OD -T libkeystone.so | grep -E 'Text|BSS|DATA' | grep -v UND | head -40
echo === saveKeystonePara
a=$($OD -T libkeystone.so | grep saveKeystonePara | awk '{print $1}')
$OD -d libkeystone.so --start-address=0x$a --stop-address=$(printf '0x%x' $((0x$a+0x400))) | grep -E 'vcmp|vmov|vldr|cmp|bl|movw' | head -60
$OD -s -j .rodata libkeystone.so | head -30

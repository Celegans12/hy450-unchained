#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt @ 0x153970' $F 2>/dev/null > /tmp/ps.txt
cat /tmp/ps.txt
for a in $(awk '{for(i=1;i<=NF;i++) if($i ~ /^0x[0-9a-f]+$/){print $i; break}}' /tmp/ps.txt); do
 r2 -q -e scr.color=0 -e asm.bytes=false -c "aaa; pd -14 @ $a; pd 2 @ $a" $F 2>/dev/null | grep -E 'str\.|"|blx|0x' | tail -18; echo =======
done

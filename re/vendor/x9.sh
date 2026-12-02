cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -c 'aaa; f~MipsLoader; axt @@ str.MipsLoader*' lib/libhalcpucomm.so 2>/dev/null
for s in $(seq $((0x8500)) 12 $((0x8900))); do
 r2 -q -e scr.color=0 -c "pd 3 @ $s" lib/libhalcpucomm.so 2>/dev/null | tr '\n' ' ' | python3 -c "
import sys,re
t=sys.stdin.read(); m=re.findall(r'0x([0-9a-f]+)\s+\S+\s+(add ip, pc, 0, 12|add ip, ip, (0x[0-9a-f]+)|ldr pc, \[ip, (0x[0-9a-f]+)\]!)',t)
" ; done

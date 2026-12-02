#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
readelf -r $A | grep -E 'delay|ini_|str_parms_get_str|atoi' > /tmp/rel.txt; cat /tmp/rel.txt
arm-linux-gnueabi-objdump -d -j .plt $A | python3 -c '
import sys,re
rel={}
for l in open("/tmp/rel.txt"):
  p=l.split(); rel[int(p[0],16)]=p[-1]
L=[l for l in sys.stdin if re.match(r"\s+[0-9a-f]+:",l)]
for i in range(len(L)-2):
  m=re.match(r"\s+([0-9a-f]+):\s+\S+\s+add\s+ip, pc, #0, 12",L[i])
  if not m: continue
  a=int(m.group(1),16)
  m2=re.search(r"add\s+ip, ip, #(\d+)",L[i+1]); m3=re.search(r"\[ip, #(\d+)\]!",L[i+2])
  if not(m2 and m3): continue
  t=a+8+int(m2.group(1))+int(m3.group(1))
  if t in rel: print(hex(a),rel[t])
' > /tmp/plt.txt; cat /tmp/plt.txt
cmd="aaa;"; while read a n; do cmd="$cmd echo == $n; axt @ $a;"; done < /tmp/plt.txt
r2 -q -e scr.color=0 -e asm.bytes=false -c "$cmd" $A 2>/dev/null

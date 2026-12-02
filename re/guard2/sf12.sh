#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
arm-linux-gnueabi-objdump -d -j .plt $F | sed -n 12,22p
arm-linux-gnueabi-objdump -d -j .plt $F | python3 -c '
import sys,re
L=[l for l in sys.stdin if re.match(r"\s+[0-9a-f]+:",l)]
for i in range(len(L)-2):
  m=re.match(r"\s+([0-9a-f]+):\s+\S+\s+add\s+ip, pc, #0, 12",L[i])
  if not m: continue
  a=int(m.group(1),16)
  m2=re.search(r"add\s+ip, ip, #(\d+)",L[i+1]); m3=re.search(r"\[ip, #(\d+)\]!",L[i+2])
  if not(m2 and m3): continue
  tgt=a+8+int(m2.group(1))+int(m3.group(1))
  if tgt in (0x165aa4,0x165470,0x165664): print(hex(a),hex(tgt))
'

#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
readelf -r $A | grep JUMP_SLOT > /tmp/rel.txt
arm-linux-gnueabi-objdump -d -j .plt $A | python3 -c '
import sys,re
rel={}
for l in open("/tmp/rel.txt"):
  p=l.split(); rel[int(p[0],16)]=p[4] if len(p)>4 else "?"
L=[l for l in sys.stdin if re.match(r"\s+[0-9a-f]+:",l)]
for i in range(len(L)-2):
  m=re.match(r"\s+([0-9a-f]+):\s+\S+\s+add\s+ip, pc, #0, 12",L[i])
  if not m: continue
  a=int(m.group(1),16)
  m2=re.search(r"add\s+ip, ip, #(\d+)",L[i+1]); m3=re.search(r"\[ip, #(\d+)\]!",L[i+2])
  if not(m2 and m3): continue
  t=a+8+int(m2.group(1))+int(m3.group(1))
  if a in (0x18890,0x188a0,0x18cd0,0x189b0,0x18f20,0x18f10,0x18800,0x18810,0x18ca0,0x18cb0,0x18cc0): print(hex(a),rel.get(t))
'
readelf -r $A | grep -E 'set_speaker_delay|save_speaker|get_speaker_delay_offset|owa'
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -c 'aaa; e asm.bits=16; pd 50 @ 0xa40c; echo ====; pd 40 @ 0xbcf8' $A 2>/dev/null

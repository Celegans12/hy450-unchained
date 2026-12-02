#!/bin/bash
K=~/ota-work/vendorlibs/lib/modules/mali_kbase.ko
O=<project>/re/mali
arm-linux-gnueabi-objdump -d --start-address=0x1d570 --stop-address=0x1e600 $K > $O/kbase_ioctl_raw.dis
python3 - <<'PY'
import re
O='<project>/re/mali/'
words=[]
for l in open(O+'kbase_ioctl_raw.dis'):
    m=re.match(r'\s+([0-9a-f]+):\s+([0-9a-f]{8})\s',l)
    if m: words.append(int(m.group(2),16))
# also movw/movt pairs
s=set()
for w in words:
    if (w>>8)&0xff==0x80 and (w>>30) in (1,2,3) : s.add(w)
txt=open(O+'kbase_ioctl_raw.dis').read()
for m in re.finditer(r'movw\s+r\d+, #\d+\s+@ 0x(80[0-9a-f]{2})',txt): s.add(int(m.group(1),16))
for w in sorted(s,key=lambda w:w&0xff):
    print('0x%08x dir=%d size=%d nr=%d'%(w,w>>30,(w>>16)&0x3fff,w&0xff))
PY

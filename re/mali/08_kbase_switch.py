import re
O='<project>/re/mali/'
lines=open(O+'kbase_ioctl_raw.dis').read().splitlines()
lit={}
for l in lines:
    m=re.match(r'\s+([0-9a-f]+):\s+([0-9a-f]{8})\s+\.word',l)
    if m: lit[int(m.group(1),16)]=int(m.group(2),16)
r3=None; vals={}
for l in lines:
    m=re.match(r'\s+([0-9a-f]+):\s+[0-9a-f]{8}\s+(.*)',l)
    if not m: continue
    a=int(m.group(1),16); t=m.group(2)
    mm=re.match(r'ldr\s+r3, \[pc, #-?\d+\]\s+@ ([0-9a-f]+)',t)
    if mm: r3=lit.get(int(mm.group(1),16)); continue
    mm=re.match(r'movw\s+r3, #(\d+)',t)
    if mm: r3=int(mm.group(1)); continue
    mm=re.match(r'(add|sub)\s+r3, r3, #(-?\d+)',t)
    if mm and r3 is not None:
        v=int(mm.group(2)); r3=(r3+v if mm.group(1)=='add' else r3-v)&0xffffffff; continue
    mm=re.match(r'cmp\s+r(1|7), r3',t)
    if mm and r3 is not None: vals[r3]=a
for v in sorted(vals,key=lambda v:(v&0xff)):
    print('0x%08x dir=%d size=%d nr=%d  (cmp @%x)'%(v,v>>30,(v>>16)&0x3fff,v&0xff,vals[v]))

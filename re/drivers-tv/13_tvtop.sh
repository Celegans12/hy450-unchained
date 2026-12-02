#!/bin/bash
M=~/ota-work/fanmod/vb/x/lib/modules/sunxi_tvtop.ko
cd /tmp; python3 - "$M" <<'PY'
import sys,re,subprocess
m=sys.argv[1]
rel=subprocess.run(['arm-linux-gnueabi-readelf','-rW',m],capture_output=True,text=True).stdout
ro=subprocess.run(['arm-linux-gnueabi-objcopy','-O','binary','-j','.rodata.str1.1',m,'/dev/stdout'],capture_output=True).stdout
cur=None; ent=[]
for l in rel.splitlines():
    mm=re.match(r"Relocation section '(\S+)'",l)
    if mm: cur=mm.group(1); continue
    mm=re.match(r'([0-9a-f]{8})\s+\S+\s+R_ARM_ABS32\s+\S+\s+(\S+)',l)
    if mm and cur=='.rel.data': ent.append(int(mm.group(1),16))
data=subprocess.run(['arm-linux-gnueabi-objcopy','-O','binary','-j','.data',m,'/dev/stdout'],capture_output=True).stdout
for name,off,end in [('tvfe',0x118,0x298),('tvcap',0x298,0x328),('tvdisp',0x328,0x3a0)]:
    out=[]
    for o in ent:
        if off<=o<end:
            v=int.from_bytes(data[o:o+4],'little'); s=ro[v:ro.find(b'\0',v)].decode(errors='replace')
            if s and re.match(r'^[a-z0-9_\-]+$',s): out.append(s)
    print(name,out)
PY

#!/bin/bash
# Resolve function-pointer tables via .rel.data relocations
cd <project>/re/drivers-tv/dis
python3 - <<'PY'
import re
def table(mod,sec,start,n):
    rel={}
    cur=None
    for l in open(f'{mod}.rel'):
        m=re.match(r"Relocation section '(\S+)'",l)
        if m: cur=m.group(1); continue
        m=re.match(r'([0-9a-f]{8})\s+\S+\s+R_ARM_ABS32\s+([0-9a-f]+)\s+(\S+)',l)
        if m and cur==sec: rel[int(m.group(1),16)]=m.group(3)
    print(f"== {mod} {sec}+0x{start:x} x{n}")
    for i in range(n):
        print(f"  [{i:2d}] {rel.get(start+4*i,'-')}")
table('demux_dev','.rel.data',0x370,86)
PY
echo "== demux_drv_mmap"
awk '/<demux_drv_mmap>:/,/^$/' demux_dev.dis | grep -v mcount

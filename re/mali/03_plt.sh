#!/bin/bash
cd ~/ota-work/vendorlibs/lib
O=<project>/re/mali
readelf -rW egl/libGLES_mali.so | awk '/\.rel\.plt/{f=1;next} f&&/R_ARM_JUMP_SLOT/{print $1, $5}' > $O/relplt.txt
python3 - <<'PY' > <project>/re/mali/plt_map.txt
import re
O='<project>/re/mali/'
# map got slot -> name; then parse plt stubs to compute their got target
got={}
for l in open(O+'relplt.txt'):
    a,n=l.split(); got[int(a,16)]=n.split('@')[0]
lines=open(O+'libGLES_mali.dis').read().split('Disassembly of section .plt:')[1].splitlines()
ins=[]
for l in lines:
    m=re.match(r'\s+([0-9a-f]+):\s+([0-9a-f]{8})\s+(.*)',l)
    if m: ins.append((int(m.group(1),16),int(m.group(2),16),m.group(3)))
def rot(imm12):
    r=(imm12>>8)*2; v=imm12&0xff
    return ((v>>r)|(v<<(32-r)))&0xffffffff if r else v
i=0
while i<len(ins):
    a,w,t=ins[i]
    if (w&0xfffff000)==0xe28fc000:
        ip=a+8+rot(w&0xfff)
        w2=ins[i+1][1]; ip+=rot(w2&0xfff)
        w3=ins[i+2][1]; ip+=(w3&0xfff)
        print('%x %s'%(a,got.get(ip,'?%x'%ip)))
        i+=3
    else: i+=1
PY
grep -E " (ioctl|getenv|open|__open_2|dlopen|dlsym|fopen|access|stat|mmap|mmap64|socket|connect|uname|readlink)$" $O/plt_map.txt

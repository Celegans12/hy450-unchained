#!/usr/bin/env python3
# usage: annot.py module.ko disasm.txt > out ; annotates literal-pool words relocated against sections
import sys,re,subprocess,struct
ko,dis=sys.argv[1],sys.argv[2]
data=open(ko,'rb').read()
# section headers
e_shoff=struct.unpack_from('<I',data,0x20)[0]; e_shentsize,e_shnum,e_shstrndx=struct.unpack_from('<HHH',data,0x2e)
secs=[]
for i in range(e_shnum):
    secs.append(struct.unpack_from('<IIIIIIIIII',data,e_shoff+i*e_shentsize))
shstr=secs[e_shstrndx][4]
def nm(o):
    e=data.index(b'\0',shstr+o); return data[shstr+o:e].decode()
S={nm(s[0]):s for s in secs}
syms={}
for l in subprocess.run(['arm-linux-gnueabi-objdump','-t',ko],capture_output=True,text=True).stdout.splitlines():
    p=l.split()
    if len(p)>=5 and re.match(r'^[0-9a-f]{8}$',p[0]):
        sec=p[-3] if len(p)>=6 else p[-3]
        try: syms.setdefault(p[-3],[]).append((int(p[0],16),int(p[-2],16),p[-1]))
        except: pass
def cstr(sec,off):
    s=S[sec]; b=s[4]+off; e=data.index(b'\0',b); return data[b:e].decode('latin1')
def symat(sec,off):
    best=None
    for a,sz,n in syms.get(sec,[]):
        if a<=off and (best is None or a>best[0]) and n!=sec: best=(a,sz,n)
    if best: return f'{best[2]}+{off-best[0]:#x}'
    return f'{sec}+{off:#x}'
lines=open(dis).read().splitlines()
for i,l in enumerate(lines):
    m=re.search(r'R_ARM_ABS32\s+(\S+)',l)
    if m and i>0:
        w=re.search(r'\.word\s+0x([0-9a-f]+)',lines[i-1])
        sec=m.group(1)
        if w and sec in S:
            off=int(w.group(1),16)
            if sec.startswith('.rodata.str'):
                l+='   ; "'+cstr(sec,off)+'"'
            else:
                l+='   ; '+symat(sec,off)
    print(l)

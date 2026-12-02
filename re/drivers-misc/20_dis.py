#!/usr/bin/env python3
# Disassemble named vmlinux functions; annotate literal-pool words that point to strings/symbols.
import subprocess,struct,re,sys,os,bisect
V=os.path.expanduser('~/ota-work/apctv/vmx/vmlinux')
funcs=sys.argv[2:]; out=open(sys.argv[1],'w')
data=open(V,'rb').read()
shoff=struct.unpack_from('<I',data,0x20)[0]; shentsize,shnum,_=struct.unpack_from('<HHH',data,0x2e)
secs=[struct.unpack_from('<IIIIII',data,shoff+i*shentsize)[3:6]+(struct.unpack_from('<I',data,shoff+i*shentsize+4)[0],) for i in range(shnum)]
def rd(a,n):
    for addr,off,size,typ in secs:
        if addr and addr<=a<addr+size and typ!=8: return data[off+a-addr:off+a-addr+n]
def cstr(a):
    b=rd(a,100)
    if not b: return None
    s=b.split(b'\0')[0]
    if len(s)>=3 and all(32<=c<127 or c in (9,10) for c in s): return s.decode()
nmo=subprocess.run(['arm-linux-gnueabi-nm','-S',V],capture_output=True,text=True).stdout
sym={};addrs=[]
for l in nmo.splitlines():
    p=l.split()
    if len(p)==4: sym.setdefault(p[3],(int(p[0],16),int(p[1],16)))
    if len(p)>=3: addrs.append((int(p[0],16),p[-1]))
addrs.sort(); keys=[a for a,_ in addrs]
def symname(a):
    i=bisect.bisect_right(keys,a)-1
    if i>=0 and a-keys[i]<0x1000: return f'{addrs[i][1]}+{a-keys[i]:#x}'
for fn in funcs:
    if fn not in sym: out.write(f'### {fn} not found\n'); continue
    a,s=sym[fn]
    d=subprocess.run(['arm-linux-gnueabi-objdump','-d','--no-show-raw-insn',f'--start-address={a:#x}',f'--stop-address={a+s:#x}',V],capture_output=True,text=True).stdout
    out.write(f'### {fn} @ {a:#x} size {s:#x}\n')
    for line in d.splitlines()[6:]:
        m=re.search(r'\.word\s+0x([0-9a-f]+)',line)
        ann=''
        if m:
            w=int(m.group(1),16); st=cstr(w)
            ann = f'   ; "{st}"' if st else (f'   ; <{symname(w)}>' if 0xc0000000<=w<0xc2000000 else '')
        out.write(line+ann+'\n')

# annotate Thumb PIC string refs (ldr rX,=off ; add rX,pc) in an Android ARM32 ELF
import re,subprocess,sys,struct
fn,out=sys.argv[1],sys.argv[2]
data=open(fn,'rb').read()
# map vaddr->file offset via program headers
ph=subprocess.run(['arm-linux-gnueabi-readelf','-lW',fn],capture_output=True,text=True).stdout
loads=[]
for l in ph.splitlines():
    p=l.split()
    if p and p[0]=='LOAD':
        off,va,fs=int(p[1],16),int(p[2],16),int(p[4],16); loads.append((va,off,fs))
def rd(va,n):
    for v,o,s in loads:
        if v<=va<v+s: return data[o+va-v:o+va-v+n]
    return None
def cstr(va):
    b=rd(va,100)
    if not b: return None
    m=re.match(rb'[\x20-\x7e\t\n]{3,}',b); return m.group().decode() if m else None
dis=subprocess.run(['arm-linux-gnueabi-objdump','-d','-Mforce-thumb','--no-show-raw-insn',fn],capture_output=True,text=True).stdout
regs={}
rx_ldr=re.compile(r'^\s*([0-9a-f]+):\s+ldr(?:\.w)?\s+(r\d+|ip|lr),\s*\[pc, #(-?\d+)\]')
rx_add=re.compile(r'^\s*([0-9a-f]+):\s+add\s+(r\d+|ip),\s*pc$')
rx_movw=re.compile(r'^\s*([0-9a-f]+):\s+movw\s+(r\d+),\s*#(\d+)')
rx_movt=re.compile(r'^\s*([0-9a-f]+):\s+movt\s+(r\d+),\s*#(\d+)')
with open(out,'w') as o:
    for l in dis.splitlines():
        m=rx_ldr.match(l)
        if m:
            a=int(m.group(1),16); lit=((a+4)&~3)+int(m.group(3)); b=rd(lit,4)
            if b: regs[m.group(2)]=struct.unpack('<I',b)[0]; l+='  ; lit=%#x'%regs[m.group(2)]
        m=rx_movw.match(l)
        if m: regs[m.group(2)]=int(m.group(3))
        m=rx_movt.match(l)
        if m and m.group(2) in regs: regs[m.group(2)]=(regs[m.group(2)]&0xffff)|(int(m.group(3))<<16)
        m=rx_add.match(l)
        if m and m.group(2) in regs:
            a=int(m.group(1),16); t=(regs[m.group(2)]+a+4)&0xffffffff; s=cstr(t)
            l+='  ; -> %#x'%t+(' "%s"'%s.replace('\n','\n')[:90] if s else '')
        o.write(l+'\n')

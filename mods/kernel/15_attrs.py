import sys,struct,subprocess
vm=sys.argv[1]; d=open(vm,'rb').read()
secs=[('.rodata',0xc0b11000,0xa21000,0x6ef88d),('.data',0xc1400000,0x12f0000,0xf5ab8)]
def rd(va,n):
    for _,b,o,s in secs:
        if b<=va<b+s: return d[o+va-b:o+va-b+n]
    return None
def cstr(va):
    x=rd(va,64); return x.split(b'\0')[0].decode() if x else '?'
syms={}
for l in subprocess.run(['nm',vm],capture_output=True,text=True).stdout.splitlines():
    p=l.split()
    if len(p)==3 and not p[2].startswith('$') and p[1] in 'tT': syms.setdefault(int(p[0],16),p[2])
base=0xc146b210; stride=int(sys.argv[2])
for i in range(19):
    name,mode,show,store=struct.unpack('<IHxxII',rd(base+i*stride,16))
    if name==0: print(i,'END'); break
    print(i,hex(base+i*stride),cstr(name),syms.get(show,hex(show)),hex(show),syms.get(store,hex(store)),hex(store))

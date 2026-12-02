import struct,re,sys
b=open(sys.argv[1],'rb').read(); base=0x4a000000
def s(va):
    o=va-base
    if 0<=o<len(b):
        m=re.match(rb'[a-z0-9_\-\.]{1,24}\x00',b[o:o+30]); return m.group()[:-1].decode() if m else None
def u(va):
    o=va-base
    if 0<=o<len(b):
        m=re.match(rb'[\x20-\x7e]{0,60}',b[o:o+60]); return m.group().decode()
for i in range(0,len(b)-24,4):
    n,mx,rep,fnp,us,hp=struct.unpack_from('<6I',b,i)
    nm=s(n)
    if nm and 0<mx<=0x400 and rep in (0,1) and base<fnp<base+len(b) and fnp&1 and base<us<base+len(b):
        print('%#x %-20s maxargs %d rep %d func %#x usage %r'%(base+i,nm,mx,rep,fnp&~1,u(us)))

import re,sys,struct
O='<project>/re/mali/'
B=open('~/ota-work/vendorlibs/lib/egl/libGLES_mali.so','rb').read()
# section map from readelf
secs=[]
for l in open(O+'readelf_hS.txt'):
    m=re.match(r'\s+\[\s*\d+\]\s+(\S+)\s+\S+\s+([0-9a-f]{8})\s+([0-9a-f]{6})\s+([0-9a-f]{6})',l)
    if m: secs.append((m.group(1),int(m.group(2),16),int(m.group(3),16),int(m.group(4),16)))
def v2o(v):
    for n,a,o,s in secs:
        if a and a<=v<a+s: return v-a+o
def cstr(v):
    o=v2o(v)
    if o is None: return None
    e=B.find(b'\0',o); return B[o:e]
pats=[p.encode() for p in sys.argv[1:]]
L=open(O+'libGLES_mali.dis').read().splitlines()
pend={}
for l in L:
    m=re.match(r'\s+([0-9a-f]+):\s+[0-9a-f ]+?\s+(ldr(?:\.w)?)\s+(r\d+), \[pc, #\d+\]\s+@ \(([0-9a-f]+)',l)
    if m:
        lo=v2o(int(m.group(4),16))
        if lo is not None: pend[m.group(3)]=struct.unpack('<I',B[lo:lo+4])[0]
        continue
    m=re.match(r'\s+([0-9a-f]+):\s+[0-9a-f]{4}\s+add\s+(r\d+), pc$',l)
    if m and m.group(2) in pend:
        t=(int(m.group(1),16)+4+pend.pop(m.group(2)))&0xffffffff
        s=cstr(t)
        if any(abs(t-x)<0x40 for x in (0x3ad6c,0xb2daa,0x81a9e,0x4075a,0x72975)) or (s and any(p in s for p in pats)): print('%s -> %x %r'%(m.group(1),t,s[:100]))

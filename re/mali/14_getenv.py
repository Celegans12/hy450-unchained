import re,struct
O='<project>/re/mali/'
B=open('~/ota-work/vendorlibs/lib/egl/libGLES_mali.so','rb').read()
L=open(O+'libGLES_mali.dis').read().splitlines()
def word(v):
    o=v if v<0x284460 else v-0x1000
    return struct.unpack('<I',B[o:o+4])[0]
def cstr(v):
    o=v if v<0x284460 else v-0x1000
    return B[o:B.find(b'\0',o)][:80]
for i,l in enumerate(L):
    if re.search(r'\sblx\s+(b94450|b94a30|b94480|b950f0|b947b0|b95100|b94b60)\b',l):
        lit={}; res=[]
        for x in L[i-25:i]:
            m=re.search(r'ldr(?:\.w)?\s+(r\d+), \[pc, #\d+\]\s+@ \(([0-9a-f]+)',x)
            if m: lit[m.group(1)]=word(int(m.group(2),16)); continue
            m=re.match(r'\s+([0-9a-f]+):\s+[0-9a-f]{4}\s+add\s+(r\d+), pc$',x)
            if m and m.group(2) in lit:
                t=(int(m.group(1),16)+4+lit[m.group(2)])&0xffffffff
                try: res.append('%s=%r'%(m.group(2),cstr(t)))
                except Exception: pass
        print(l.split(':')[0].strip(), l.split('<')[0].split()[-1], res[-3:])

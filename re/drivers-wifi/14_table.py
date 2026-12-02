import sys, struct, subprocess, re
p = sys.argv[1]; data = open(p,'rb').read()
segs=[]
for l in subprocess.run(['readelf','-lW',p],capture_output=True,text=True).stdout.splitlines():
    m = re.match(r'\s*LOAD\s+0x([0-9a-f]+)\s+0x([0-9a-f]+)\s+0x[0-9a-f]+\s+0x([0-9a-f]+)', l)
    if m: segs.append((int(m[2],16), int(m[1],16), int(m[3],16)))
def v2o(v):
    for va,off,sz in segs:
        if va <= v < va+sz: return off+v-va
rel=set()
for l in subprocess.run(['readelf','-rW',p],capture_output=True,text=True).stdout.splitlines():
    m = re.match(r'([0-9a-f]{8})\s+[0-9a-f]+\s+R_ARM_RELATIVE', l)
    if m: rel.add(int(m[1],16))
def cstr(v):
    o=v2o(v)
    if o is None: return None
    e=data.find(b'\0',o); s=data[o:e]
    return s.decode() if 0<len(s)<40 and all(32<=c<127 for c in s) else None
secs=[]
for l in subprocess.run(['readelf','-SW',p],capture_output=True,text=True).stdout.splitlines():
    m=re.search(r'\]\s+(\.data\.rel\.ro|\.data)\s+\S+\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)', l)
    if m: secs.append((m[1],int(m[2],16),int(m[3],16),int(m[4],16)))
for name,addr,off,size in secs:
    out=[]
    for i in range(size//4):
        a=addr+4*i; w=struct.unpack_from('<I',data,off+4*i)[0]
        s=cstr(w) if a in rel else None
        out.append(s if s else hex(w))
    print(name,' '.join(out))

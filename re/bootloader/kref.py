import struct,subprocess,re,bisect
V='~/ota-work/apctv/vmx/vmlinux'
r=subprocess.run(['arm-linux-gnueabi-readelf','-SW',V],capture_output=True,text=True).stdout
secs={}
for l in r.splitlines():
    m=re.match(r'\s*\[\s*\d+\]\s+(\S+)\s+\S+\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)',l)
    if m: secs[m.group(1)]=(int(m.group(2),16),int(m.group(3),16),int(m.group(4),16))
f=open(V,'rb')
def sec(n):
    a,o,s=secs[n]; f.seek(o); return a,f.read(s)
ra,rd=sec('.rodata'); ta,td=sec('.text')
syms=[]
for l in subprocess.run(['arm-linux-gnueabi-nm','-n',V],capture_output=True,text=True).stdout.splitlines():
    p=l.split()
    if len(p)==3 and p[1] in 'tT': syms.append((int(p[0],16),p[2]))
addrs=[s[0] for s in syms]
for w in [b'sysrecovery\0',b'usb-recovery\0',b'efex\0']:
    i=rd.find(w)
    while i>=0 and rd[i-1]!=0: i=rd.find(w,i+1)
    va=ra+i; print(w,hex(va))
    pat=struct.pack('<I',va); j=td.find(pat)
    while j>=0:
        k=bisect.bisect_right(addrs,ta+j)-1; print('   lit at',hex(ta+j),'in',syms[k][1]); j=td.find(pat,j+1)
print('--- data tables')
for n in ('.data','.rodata'):
    a,d=sec(n)
    for va in (0xc118673a,0xc1186746,0xc1186716):
        j=d.find(struct.pack('<I',va))
        while j>=0:
            print(n,hex(a+j),'->',hex(va), ' neighbours:',[hex(x) for x in struct.unpack_from('<8I',d,j-8)]); j=d.find(struct.pack('<I',va),j+1)
dd=dict()
print('--- reboot mode table (kernel rodata 0xc0ebd5a4)')
a,d=sec('.rodata')
def cs(va):
    for n in ('.rodata',):
        A,D=sec(n)
        if A<=va<A+len(D): return D[va-A:va-A+24].split(b'\0')[0]
o=0xc0ebd5a4-a
for i in range(12):
    p,v=struct.unpack_from('<II',d,o+8*i)
    if p==0: break
    print('  %-16s -> %#x'%(cs(p),v))

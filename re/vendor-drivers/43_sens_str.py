import struct,sys,os
# Full NUL-terminated strings from the stock vmlinux (no 80-byte cap). ADDR or p:ADDR (dereference).
V=os.path.expanduser('~/ota-work/apctv/vmx/vmlinux'); d=open(V,'rb').read()
sh,=struct.unpack_from('<I',d,0x20); es,n=struct.unpack_from('<HH',d,0x2e)
secs=[struct.unpack_from('<10I',d,sh+i*es) for i in range(n)]
def off(a):
    for s in secs:
        if s[3] and s[1]!=8 and s[3]<=a<s[3]+s[5]: return s[4]+a-s[3]
def rd(a):
    o=off(a); return None if o is None else d[o:o+600].split(b'\0')[0]
for a in sys.argv[1:]:
    if a.startswith('p:'):
        x=int(a[2:],16); raw=struct.unpack_from('<I',d,off(x))[0]; print(a, hex(raw), rd(raw))
    else: print(a, rd(int(a,16)))

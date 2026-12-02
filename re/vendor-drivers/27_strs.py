import struct,sys,os
V=os.path.expanduser('~/ota-work/apctv/vmx/vmlinux'); d=open(V,'rb').read()
sh,=struct.unpack_from('<I',d,0x20); es,n=struct.unpack_from('<HH',d,0x2e)
secs=[struct.unpack_from('<10I',d,sh+i*es) for i in range(n)]
def rd(a):
    for s in secs:
        if s[3] and s[1]!=8 and s[3]<=a<s[3]+s[5]: o=s[4]+a-s[3]; return d[o:o+80].split(b'\0')[0]
for a in sys.argv[1:]:
    if a.startswith('p:'):
        x=int(a[2:],16); raw=None
        for sct in secs:
            if sct[3] and sct[1]!=8 and sct[3]<=x<sct[3]+sct[5]: o=sct[4]+x-sct[3]; raw=struct.unpack_from('<I',d,o)[0]
        print(a, hex(raw), rd(raw))
    else: print(a, rd(int(a,16)))
# pointer mode: p:ADDR -> read 4-byte pointer then string

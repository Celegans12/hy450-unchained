import struct,sys,os
# Find kernel_param entries (__param section) whose arg points at the given address(es).
V=os.path.expanduser('~/ota-work/apctv/vmx/vmlinux'); d=open(V,'rb').read()
sh,=struct.unpack_from('<I',d,0x20); es,n=struct.unpack_from('<HH',d,0x2e); shstr,=struct.unpack_from('<H',d,0x32)
secs=[struct.unpack_from('<10I',d,sh+i*es) for i in range(n)]
so=secs[shstr][4]
def nm(s): return d[so+s[0]:so+s[0]+40].split(b'\0')[0]
def rd(a):
    for s in secs:
        if s[3] and s[1]!=8 and s[3]<=a<s[3]+s[5]: o=s[4]+a-s[3]; return d[o:o+60].split(b'\0')[0]
want=[int(a,16) for a in sys.argv[1:]]
for s in secs:
    if nm(s)==b'__param':
        for o in range(0,s[5],20):
            name,mod,ops,perm,lvl,fl,arg=struct.unpack_from('<IIIHbBI',d,s[4]+o)
            if arg in want: print(hex(s[3]+o), rd(name), 'perm=%o'%perm, hex(ops), hex(arg))

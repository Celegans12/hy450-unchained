import re,zlib
B='<project>/re/display/out'
a=open(B+'/feb/mips/database.TSE','rb').read(); b=open(B+'/jul/mips/database.TSE','rb').read()
for off in (0x1be0b,0x2ee27):
    names=[(m.start(),m.group()) for m in re.finditer(rb'[A-Za-z_][A-Za-z0-9_:\-]{4,}',b[:off])]
    print(hex(off),[ (hex(s),n) for s,n in names[-4:]])
    print(' feb',a[off-16:off+48].hex()); print(' jul',b[off-16:off+48].hex())
# crc checks
import glob,struct
for f in sorted(glob.glob(B+'/jul/mips/*.TSE'))+[B+'/feb/mips/database.TSE']:
    d=open(f,'rb').read(); ln,crc=struct.unpack_from('<II',d,0x12); pad=struct.unpack_from('<H',d,0x10)[0]
    c={'body':zlib.crc32(d[0x1a:]),'len':zlib.crc32(d[0x1a:ln]),'hdr0':zlib.crc32(d[:0x16]+d[0x1a:])}
    print(f.split('/')[-1], hex(crc), [k for k,v in c.items() if v==crc])
# table names in database / project 0x30
for f in ['database.TSE','ProjectID_0x0030.TSE','pq_custom.TSE']:
    d=open(B+'/jul/mips/'+f,'rb').read()
    ns=sorted(set(m.group().decode() for m in re.finditer(rb'[A-Z][A-Za-z0-9_]{5,}',d)))
    print('==',f,len(ns)); print(' '.join(ns)[:4000])

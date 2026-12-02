import struct,zlib,re
E='<project>/backup/emmc-head-2713MiB.img'
f=open(E,'rb'); f.seek(0x600000); ss=f.read(0x40000)  # 256KiB
def pr(b): return ''.join(chr(c) if 32<=c<127 else '.' for c in b)
for i in range(0,len(ss),0x1000):
    blk=ss[i:i+0x1000]
    if blk.count(0)==len(blk) or blk.count(0xff)==len(blk): continue
    nz=len(blk)-blk.count(0)
    print('item',i//0x1000,hex(0x600000+i),'nonzero',nz,'| first64:',pr(blk[:64]))
# map item
m=ss[:0x1000]
print('MAP item raw printable:', pr(m[:0x200]))

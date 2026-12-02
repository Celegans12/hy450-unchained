import struct,zlib,math,collections
E='<project>/backup/emmc-head-2713MiB.img'
f=open(E,'rb'); f.seek(0x600000); ss=f.read(0x10000)
def ent(b):
    if not b: return 0
    c=collections.Counter(b); n=len(b); return -sum(v/n*math.log2(v/n) for v in c.values())
def pr(b): return ''.join(chr(c) if 32<=c<127 else '.' for c in b)
for i in range(2,14,2):
    blk=ss[i*0x1000:(i+1)*0x1000]; twin=ss[(i+1)*0x1000:(i+2)*0x1000]
    magic=blk[:4].hex(); w1=struct.unpack_from('<I',blk,4)[0]
    name=blk[8:72].split(b'\0')[0].decode()
    hdr=struct.unpack_from('<8I',blk,72)
    # find last nonzero
    last=max(j for j in range(len(blk)) if blk[j]); 
    print(f'{name:18s} magic={magic} w1={w1:#x} hdr_words={[hex(x) for x in hdr]} last_nz={last:#x} copies_equal={blk==twin}')
    # guess data start at 72+32=104 ; length = ?
    for ds in (0x68,0x6c,0x70):
        pass
    data=blk[0x68:last+1]
    print(f'    data@0x68 len~{len(data)} entropy={ent(data):.2f} first8={data[:8].hex()} printable_ratio={sum(32<=c<127 for c in data)/max(1,len(data)):.2f}')
    if name in('snum','wifiBleDatas'):
        # show structure only, masked
        s=pr(data)
        print('    masked:', s[:6]+'*'*max(0,min(len(s),60)-6))

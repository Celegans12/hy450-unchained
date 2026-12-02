# Read-only eMMC head map: GPT parse, gaps, run classification, magic scan
import struct, sys, uuid, zlib
IMG='<project>/backup/emmc-head-2713MiB.img'
f=open(IMG,'rb')
def rd(o,n): f.seek(o); return f.read(n)
size=f.seek(0,2); print('image size',size, hex(size), 'sectors',size//512)
mbr=rd(0,512); print('MBR sig',mbr[510:512].hex(),'ptype0',hex(mbr[0x1c2]),'nonzero bytes in MBR', sum(1 for b in mbr if b))
h=rd(512,92)
sig,rev,hs,hcrc,_,cur,bak,fu,lu=struct.unpack('<8sIIIIQQQQ',h[:56])
guid=uuid.UUID(bytes_le=h[56:72]); ent_lba,nent,esz,ecrc=struct.unpack('<QIII',h[72:92])
print('GPT',sig,hex(rev),'cur',cur,'backup',bak,'first_usable',fu,'last_usable',lu,'disk',guid,'entries@',ent_lba,nent,esz)
hh=bytearray(rd(512,hs)); hh[16:20]=b'\0'*4; print('hdr crc ok', zlib.crc32(hh)==hcrc)
ents=rd(ent_lba*512,nent*esz); print('entries crc ok', zlib.crc32(ents)==ecrc)
parts=[]
for i in range(nent):
    e=ents[i*esz:(i+1)*esz]
    if e[:16]==b'\0'*16: continue
    tg=uuid.UUID(bytes_le=e[:16]); s,en,attr=struct.unpack('<QQQ',e[32:56]); nm=e[56:128].decode('utf-16le').rstrip('\0')
    parts.append((s,en,nm,attr,tg))
for p in parts: print(f'  {p[2]:18s} {p[0]:9d}-{p[1]:9d} attr={p[3]:#x} type={p[4]}')
# gaps
parts.sort(); prev=fu
gaps=[(0,parts[0][0])]
for s,en,nm,_,_ in parts:
    if s>prev and prev!=fu: gaps.append((prev,s))
    prev=max(prev,en+1)
print('gaps (LBA):',gaps)
print('last part end',parts[-1][1],'image covers to',size//512)
# run classification in 512B units over head region
end=parts[0][0]*512
def cls(b):
    if b.count(0)==len(b): return 'zero'
    if b.count(0xff)==len(b): return 'ff'
    return 'data'
runs=[]; cur=None; st=0
for o in range(0,end,512):
    c=cls(rd(o,512))
    if c!=cur:
        if cur: runs.append((st,o,cur))
        cur=c; st=o
runs.append((st,end,cur))
print('\nRUNS (0 .. first partition):')
for s,e,c in runs:
    if c=='data' or e-s>=0x10000: print(f'  {s:#010x}-{e:#010x} {e-s:9d} {c:4s} head={rd(s,16).hex() if c=="data" else ""}')
print('total runs',len(runs))

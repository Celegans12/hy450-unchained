# Identify head regions in detail (read-only)
import struct, hashlib, zlib, re
IMG='<project>/backup/emmc-head-2713MiB.img'
FW='<project>/re/bootloader/work/fw/'
VF='<project>/vendor-fw/hy450-androidpctv/extracted/'
f=open(IMG,'rb')
def rd(o,n): f.seek(o); return f.read(n)
def h(b): return hashlib.sha256(b).hexdigest()[:16]
def load(p):
    try: return open(p,'rb').read()
    except Exception as e: return None
print('== MBR nonzero bytes:', [(i,hex(b)) for i,b in enumerate(rd(0,512)) if b])
print('== 0x1400000 vs 0x0 first 0x1200:', rd(0x1400000,0x1200)==rd(0,0x1200))
d=rd(0x1400000,0x1200); a=rd(0,0x1200)
print('   diff offsets:', [hex(i) for i in range(len(d)) if d[i]!=a[i]][:40])
print('   0x1400200 head', d[0x200:0x260].hex())
# boot0 copies
b1=rd(0x2000,32768); b2=rd(0x20000,32768)
print('== boot0 copies equal:', b1==b2, 'diff count', sum(1 for i in range(32768) if b1[i]!=b2[i]))
for nm in ['feb_boot0.bin','boot0_sdcard.fex','boot0_nand.fex']:
    r=load(FW+nm); 
    if r: print('  vs',nm,'copy1 diffs',sum(1 for i in range(32768) if r[i]!=b1[i]),'copy2 diffs',sum(1 for i in range(32768) if r[i]!=b2[i]))
vb=load(VF+'boot0_sdcard.fex')
if vb: print('  vs vendor-fw boot0_sdcard.fex diffs', sum(1 for i in range(32768) if vb[i]!=b1[i]))
print('  boot0 checksum fields', b1[0xc:0x10].hex(), b2[0xc:0x10].hex())
# package copies
p1=rd(0xC00000,1245184); p2=rd(0x1004000,1245184)
print('== package copies equal:', p1==p2, h(p1), h(p2))
for nm,pth in [('feb_pkg',FW+'feb_pkg.bin'),('july_pkg',FW+'boot_package.fex'),('vendorfw_pkg',VF+'boot_package.fex')]:
    r=load(pth)
    if r: print('  ==',nm, r==p1, h(r))
print('  add_sum', p1[0x14:0x18].hex())
# tail of package region beyond 1245184 to next marker
print('  bytes after pkg end nonzero (0xC00000+0x130000 .. 0x1004000):', sum(1 for b in rd(0xC00000+0x130000,0x1004000-0xC00000-0x130000) if b))
print('  bytes after pkg2 end nonzero (..0x1400000):', sum(1 for b in rd(0x1004000+0x130000,0x1400000-0x1004000-0x130000) if b))
# region 0xBF7000-0xC00000
r=rd(0xBF7000,0x9000)
print('== 0xBF7000 sdmmc_arg block:'); print(rd(0xBF7000,512).hex())
print('  strings:', re.findall(rb'[ -~]{4,}', rd(0xBF7000,512)))
print('== 0xBF8000 (5120 B) first 128:', rd(0xBF8000,128).hex())
blk=rd(0xBF8000,5120)
for i in range(0,5120,512): print('   sector',hex(0xBF8000+i), h(blk[i:i+512]), blk[i:i+16].hex())
# 0x12A6000
z=rd(0x12A6000,0x100000); print('== 0x12A6000 1MiB nonzero', sum(1 for b in z if b))
# secure storage map
ss=rd(0x600000,0x200)
print('== secstore map (0x600000):', re.findall(rb'[ -~]+', ss.split(b'\0'*8)[0]))
mp=ss.split(b'\0\0')[0]
for i in range(0, 0xE000, 0x1000):
    blk=rd(0x600000+i,0x1000)
    nz=sum(1 for b in blk if b)
    nm=blk[8:8+32].split(b'\0')[0] if blk[:4]==bytes.fromhex('48392517') else b''
    ln=struct.unpack('<I',blk[0x20:0x24])[0] if nm else 0
    print(f'   {0x600000+i:#x} nz={nz:5d} magic={blk[:4].hex()} name={nm!r} ')
print('  secstore region after 0x60E000 nonzero to 0xBF7000:', sum(1 for b in rd(0x60E000,0xBF7000-0x60E000) if b))

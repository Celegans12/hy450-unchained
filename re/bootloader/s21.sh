B=<project>/backup/emmc-head-2713MiB.img
python3 -I - <<'P'
B='<project>/backup/emmc-head-2713MiB.img'
f=open(B,'rb')
for off in (0x2000,0x20000,0xC00000,0x1004000,0x12A6000):
    f.seek(off); d=f.read(0x100000)
    nz=sum(1 for x in d if x)
    print(hex(off), d[:16].hex(), d[4:12], 'nonzero bytes in 1MiB:',nz)
# GPT first partition start
f.seek(512); h=f.read(92); import struct
print('GPT sig',h[:8], 'first usable LBA',struct.unpack_from('<Q',h,40)[0])
f.seek(1024); e=f.read(128); print('part1 first LBA',struct.unpack_from('<Q',e,32)[0], e[56:56+72].decode('utf-16le').rstrip('\0'))
P

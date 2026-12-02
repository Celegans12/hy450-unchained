. <project>/mods/kernel/env.sh
VM=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}nm -n $VM | grep -iE 'memremap' | head -20
# find words equal to sunxi_memremap_ioctl address in .data/.rodata
python3 - $VM <<'PY'
import sys,struct
d=open(sys.argv[1],'rb').read()
# section table via readelf output is easier: hardcode from earlier: .rodata va c0b11000 off a21000 size 6ef88d ; .data va c1400000 off 12f0000 size f5ab8
for name,va,off,sz in [('.rodata',0xc0b11000,0xa21000,0x6ef88d),('.data',0xc1400000,0x12f0000,0xf5ab8)]:
    blob=d[off:off+sz]
    for tgt in (0xc0571964,):
        i=blob.find(struct.pack('<I',tgt))
        while i!=-1:
            print(name,hex(va+i)); i=blob.find(struct.pack('<I',tgt),i+4)
PY

"""Extract the currently installed boot0 and U-Boot package (sunxi-package) from the raw eMMC backup,
and compare their format with the vendor's custom.zip / factory image files.
boot0 (eGON.BT0): magic at +4, length at +0x10. sunxi-package: total length in header."""
import struct, zipfile, hashlib, os
raw = open('<project>/backup/emmc-head-2713MiB.img', 'rb')
def rd(off, n): raw.seek(off); return raw.read(n)
OUT = os.path.expanduser('~/ota-work/current-bootloader'); os.makedirs(OUT, exist_ok=True)
for off in (8 * 1024, 128 * 1024):
    h = rd(off, 64)
    print(f'boot0 @ {off:#x}: magic {h[4:12]} length {struct.unpack_from("<I", h, 0x10)[0]} checksum {struct.unpack_from("<I", h, 0x0c)[0]:#x}')
b0len = struct.unpack_from('<I', rd(8192, 64), 0x10)[0]
boot0 = rd(8192, b0len)
open(f'{OUT}/boot0_sdcard.fex', 'wb').write(boot0)
for off in (0xC00000, 0x1004000):
    h = rd(off, 64)
    print(f'pkg @ {off:#x}: magic {h[:13]} u32s {[hex(x) for x in struct.unpack_from("<8I", h, 16)]}')
# sunxi-package header: magic[16], version u32, checksum u32, align u32, total_length? (find by matching vendor file size)
vend = zipfile.ZipFile('<project>/ota/custom.img')
vu, vb = vend.read('u-boot.fex'), vend.read('boot0_sdcard.fex')
print('vendor 0523 u-boot.fex', len(vu), 'header u32s', [hex(x) for x in struct.unpack_from('<8I', vu, 16)])
print('vendor 0523 boot0_sdcard.fex', len(vb), 'magic', vb[4:12], 'len', struct.unpack_from('<I', vb, 0x10)[0])
# total length field: take the u32 in the vendor header that equals its file size (or close)
fields = struct.unpack_from('<8I', vu, 16)
idx = next((i for i, x in enumerate(fields) if x == len(vu)), None)
print('length field index in header:', idx)
cur_hdr = struct.unpack_from('<8I', rd(0xC00000, 64), 16)
pkglen = cur_hdr[idx] if idx is not None else None
print('current package length:', pkglen)
if pkglen:
    pkg = rd(0xC00000, pkglen); bak = rd(0x1004000, pkglen)
    print('primary == backup copy:', pkg == bak)
    open(f'{OUT}/u-boot.fex', 'wb').write(pkg)
    print('current U-Boot string:', [s for s in pkg.split(b'\0') if b'U-Boot 2018' in s][:1])
print('saved to', OUT, os.listdir(OUT))

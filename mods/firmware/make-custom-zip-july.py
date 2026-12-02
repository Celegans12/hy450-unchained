"""custom.zip for the July OTA, mirroring the vendor's own custom.zip layout:
  boot0_nand.fex, boot0_sdcard.fex, u-boot.fex (sunxi-package = factory boot_package.fex),
  toc0.fex, toc1.fex  -> from the verified July factory image (bootloader 2018.05-00024)
  env.fex, Reserve0.fex -> OUR current copies (keep user settings)
Padded to 4 KiB inside the zip comment (libziparchive rejects bytes after the EOCD)."""
import io, struct, sys, zipfile, hashlib
X = '<project>/vendor-fw/hy450-androidpctv/extracted/'
P = '<project>/backup/partitions/'
img = '<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img'
vend = zipfile.ZipFile('<project>/ota/custom.img')

# read small entries straight from the factory image (awimg v0x415 layout)
def awimg(name):
    f = open(img, 'rb'); hdr = f.read(1024); n = struct.unpack_from('<I', hdr, 0x3C)[0]
    for i in range(n):
        f.seek(1024 + i * 1024); h = f.read(1024)
        if h[36:36 + 256].split(b'\0')[0].decode() == name:
            ln, off = struct.unpack_from('<I', h, 0x12C)[0], struct.unpack_from('<I', h, 0x134)[0]
            f.seek(off); return f.read(ln)
    raise KeyError(name)

files = {
    'boot0_nand.fex': awimg('boot0_nand.fex'),
    'boot0_sdcard.fex': awimg('boot0_sdcard.fex'),
    'u-boot.fex': awimg('boot_package.fex'),
    'toc0.fex': awimg('toc0.fex'),
    'toc1.fex': awimg('toc1.fex'),
    'env.fex': open(P + 'env_a.img', 'rb').read()[:131072],   # vendor env.fex size (U-Boot env size)
    'Reserve0.fex': open(P + 'Reserve0_a.img', 'rb').read(),
}
# sanity: same formats/sizes as the vendor's May custom.zip
for n, d in files.items():
    v = vend.read(n) if n in vend.namelist() else None
    tag = ''
    if n.startswith('boot0'): tag = f'magic {d[4:12]} len {struct.unpack_from("<I", d, 0x10)[0]}'
    if n == 'u-boot.fex': tag = f'magic {d[:13]} pkglen {struct.unpack_from("<I", d, 36)[0]} ver ' + \
        str([s for s in d.split(b"\0") if b"U-Boot 2018" in s][:1])
    print(f'{n:18s} {len(d):>9} B  vendor-May {len(v) if v else "-":>9}  {tag}')
    if n in ('toc0.fex', 'toc1.fex'): print('   content', d, ' vendor-May', v)
    if v is not None and n not in ('env.fex', 'Reserve0.fex'):
        assert len(d) == len(v), f'{n}: size differs from vendor format'
order = ['env.fex', 'boot0_nand.fex', 'boot0_sdcard.fex', 'u-boot.fex', 'toc1.fex', 'toc0.fex', 'Reserve0.fex']  # vendor order
def build(cl):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', compression=zipfile.ZIP_STORED) as z:
        for n in order: z.writestr(n, files[n])
        z.comment = b'\0' * cl
    return buf.getvalue()
data = build(-len(build(0)) % 4096)
e = data.rfind(b'PK\x05\x06')
assert len(data) % 4096 == 0 and e + 22 + struct.unpack_from('<H', data, e + 20)[0] == len(data)
open(sys.argv[1], 'wb').write(data)
print('custom.zip', len(data), 'bytes, sha256', hashlib.sha256(data).hexdigest()[:16], 'entries', order)
print('vendor May custom.zip order:', vend.namelist())

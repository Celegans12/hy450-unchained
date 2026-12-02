"""Extract kernel from an Android boot image (header v3), unpack zImage payload,
and pull embedded kernel config (IKCONFIG) if present. Read-only on input.
usage: python3 kernel_extract.py boot.img outdir"""
import struct, sys, os, gzip, lzma, zlib, re, subprocess

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
b = open(src, 'rb').read()
assert b[:8] == b'ANDROID!'
ksz, rsz, osv, hsz = struct.unpack('<IIII', b[8:24])
ver = struct.unpack('<I', b[40:44])[0]
page = 4096
kernel = b[page:page + ksz]
ramdisk = b[page + -(-ksz // page) * page: page + -(-ksz // page) * page + rsz]
open(f'{out}/kernel.zImage', 'wb').write(kernel)
open(f'{out}/ramdisk.img', 'wb').write(ramdisk)
print(f'header v{ver}: kernel {ksz} bytes, ramdisk {rsz} bytes')
print('zImage magic' , kernel[0x24:0x28].hex(), '(18286f01 = ARM zImage)' )

# find compressed payload inside zImage
img = None
for name, sig, fn in (('gzip', b'\x1f\x8b\x08', lambda d: zlib.decompressobj(31).decompress(d)),
                      ('xz', b'\xfd7zXZ\x00', lambda d: lzma.LZMADecompressor().decompress(d)),
                      ('lzma', b'\x5d\x00\x00', lambda d: lzma.LZMADecompressor(format=lzma.FORMAT_ALONE).decompress(d))):
    for m in re.finditer(re.escape(sig), kernel):
        try:
            d = fn(kernel[m.start():])
            if len(d) > 4_000_000:
                img = d; print(f'payload: {name} at {m.start():#x} -> {len(d)} bytes'); break
        except Exception:
            pass
    if img: break
if img is None:
    for tool, sig in (('lz4', b'\x02\x21\x4c\x18'),):
        i = kernel.find(sig)
        if i >= 0:
            open(f'{out}/payload.lz4', 'wb').write(kernel[i:])
            r = subprocess.run(['lz4', '-dc', f'{out}/payload.lz4'], capture_output=True)
            if len(r.stdout) > 4_000_000:
                img = r.stdout; print(f'payload: lz4-legacy at {i:#x} -> {len(img)} bytes')
if img is None:
    img = kernel; print('payload: uncompressed?')
open(f'{out}/Image', 'wb').write(img)

v = re.search(rb'Linux version [ -~]+', img)
print(v.group(0).decode() if v else 'no version string')
i = img.find(b'IKCFG_ST')
if i >= 0:
    j = img.find(b'IKCFG_ED', i)
    cfg = gzip.decompress(img[i + 8:j])
    open(f'{out}/kernel.config', 'wb').write(cfg)
    print(f'embedded config: {len(cfg.splitlines())} lines -> kernel.config')
else:
    print('no embedded IKCONFIG')
print('kallsyms markers:', len(re.findall(rb'kallsyms', img)))

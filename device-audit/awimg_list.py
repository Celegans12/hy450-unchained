"""List (and optionally extract) entries of an Allwinner IMAGEWTY firmware image (unencrypted v3/v1 layout).
usage: python -I awimg_list.py image.img [outdir name1 name2 ...]"""
import struct, sys, os

f = open(sys.argv[1], 'rb')
hdr = f.read(1024)
print('magic', hdr[:8], 'header_version %#x' % struct.unpack_from('<I', hdr, 8)[0])
if hdr[:8] != b'IMAGEWTY':
    sys.exit('encrypted or unknown image format')
hv = struct.unpack_from('<I', hdr, 8)[0]
num = struct.unpack_from('<I', hdr, 0x3C)[0]
print('files:', num)
entries = []
for i in range(num):
    f.seek(1024 + i * 1024)
    h = f.read(1024)
    # Layout A (name at 0x3c) vs layout B (name at 0x24, sizes at 0x124/0x12c/0x134); header_version alone does not
    # decide it (a 0x300 H616 image from 2026 uses layout B), so pick the one whose name field is printable.
    use_a = hv == 0x300 and h[60:61] not in (b'', b'\0') and h[36:37] in (b'\0',)
    if use_a:
        maintype = h[8:16].rstrip(b'\0 ').decode(errors='replace'); subtype = h[16:32].rstrip(b'\0 ').decode(errors='replace')
        stored, orig, off = struct.unpack_from('<I', h, 36)[0], struct.unpack_from('<I', h, 44)[0], struct.unpack_from('<I', h, 52)[0]
        name = h[60:316].split(b'\0')[0].decode(errors='replace')
    else:
        maintype = h[8:16].decode('ascii', 'replace'); subtype = h[16:32].decode('ascii', 'replace')
        name = h[36:36 + 256].split(b'\0')[0].decode('ascii', 'replace')
        stored = struct.unpack_from('<I', h, 0x124)[0]
        orig = struct.unpack_from('<I', h, 0x12C)[0]
        off = struct.unpack_from('<I', h, 0x134)[0]
    entries.append((name, maintype, subtype, stored, orig, off))
    print(f'{name:28s} {maintype:10s} {subtype:18s} size {orig:>11}  off {off:#x}')
if len(sys.argv) > 2:
    out = sys.argv[2]; want = set(sys.argv[3:]); os.makedirs(out, exist_ok=True)
    for name, _, _, stored, orig, off in entries:
        if want and name not in want: continue
        f.seek(off); left = orig
        with open(os.path.join(out, os.path.basename(name)), 'wb') as o:
            while left:
                b = f.read(min(left, 8 << 20)); o.write(b); left -= len(b)
        print('extracted', name)

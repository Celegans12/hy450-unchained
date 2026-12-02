"""Minimal Android dynamic-partition (super / LP metadata) unpacker. Read-only on input.
usage: python -I lp_unpack.py super.img outdir [names...]"""
import struct, sys, os

src, outdir = sys.argv[1], sys.argv[2]
want = set(sys.argv[3:])
f = open(src, 'rb')
f.seek(4096)
geo = f.read(4096)
assert struct.unpack('<I', geo[:4])[0] == 0x616c4467, 'no LP geometry'
meta_max = struct.unpack('<I', geo[40:44])[0]
f.seek(4096 + 4096 * 2)  # reserved + primary/backup geometry -> metadata slot 0
hdr = f.read(meta_max)
magic, major, minor, hsize = struct.unpack('<IHHI', hdr[:12])
assert magic == 0x414C5030, hex(magic)
off = 12 + 32
tables_size = struct.unpack('<I', hdr[off:off+4])[0]; off += 4 + 32
descs = []
for _ in range(4):
    descs.append(struct.unpack('<III', hdr[off:off+12])); off += 12
tables = hdr[hsize:hsize + tables_size]
def table(i):
    o, n, sz = descs[i]
    return [tables[o + k*sz: o + (k+1)*sz] for k in range(n)]
parts = table(0); exts = table(1)
os.makedirs(outdir, exist_ok=True)
for p in parts:
    name = p[:36].rstrip(b'\0').decode()
    attrs, first, num, grp = struct.unpack('<IIII', p[36:52])
    size = 0; segs = []
    for e in exts[first:first+num]:
        nsec, ttype, tdata, tsrc = struct.unpack('<QIQI', e[:24])
        segs.append((nsec, ttype, tdata)); size += nsec * 512
    print(f'{name:16s} extents={num} size={size}')
    if want and name not in want: continue
    with open(os.path.join(outdir, name + '.img'), 'wb') as out:
        for nsec, ttype, tdata in segs:
            if ttype == 0:
                f.seek(tdata * 512); left = nsec * 512
                while left:
                    b = f.read(min(left, 8 << 20)); out.write(b); left -= len(b)
            else:
                out.write(b'\0' * nsec * 512)

"""Minimal reader for Android dynamic-partition (LP) metadata in a raw super image.
usage: python -I lp_extract.py super.raw [outdir name1 name2 ...]   (lists all partitions; extracts the named ones)"""
import struct, sys, os

f = open(sys.argv[1], 'rb')
f.seek(4096)
g = f.read(4096)
magic, struct_size = struct.unpack_from('<II', g, 0)
assert magic == 0x616c4467, 'no LP geometry'
meta_max, slots, block_size = struct.unpack_from('<III', g, 8 + 32)
base = 4096 + 2 * 4096                      # primary metadata, slot 0
f.seek(base)
h = f.read(256)
hm, major, minor, hsize = struct.unpack_from('<IHHI', h, 0)
assert hm == 0x414C5030, 'no LP metadata header'
off = 12 + 32
tables_size = struct.unpack_from('<I', h, off)[0]; off += 4 + 32
desc = [struct.unpack_from('<III', h, off + i * 12) for i in range(4)]  # partitions, extents, groups, block devices
f.seek(base + hsize)
t = f.read(tables_size)
(po, pn, pe), (eo, en, ee) = desc[0], desc[1]
exts = [struct.unpack_from('<QIQI', t, eo + i * ee) for i in range(en)]
parts = []
for i in range(pn):
    e = t[po + i * pe: po + (i + 1) * pe]
    name = e[:36].split(b'\0')[0].decode()
    attr, first, num, grp = struct.unpack_from('<IIII', e, 36)
    parts.append((name, exts[first:first + num]))
    size = sum(x[0] for x in exts[first:first + num]) * 512
    print(f'{name:24s} {size:>12} bytes  extents {num}')
if len(sys.argv) > 2:
    out = sys.argv[2]; want = set(sys.argv[3:]); os.makedirs(out, exist_ok=True)
    for name, ex in parts:
        if name not in want: continue
        with open(os.path.join(out, name + '.img'), 'wb') as o:
            for nsec, ttype, tdata, src in ex:
                if ttype != 0: o.seek(nsec * 512, 1); continue   # zero extent
                f.seek(tdata * 512); left = nsec * 512
                while left:
                    b = f.read(min(left, 8 << 20)); o.write(b); left -= len(b)
        print('extracted', name)

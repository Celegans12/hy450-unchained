#!/usr/bin/env python3
"""Analyse one AFBC frame dumped by cedrus (afbc_dump_afbc) next to its linear NV12 twin (afbc_dump_nv12).

usage: afbc_analyze.py afbc.bin nv12.bin WIDTH HEIGHT [top_crop]

Reports: header array size, body offsets (sparse layout / stride), the 6-bit subblock size fields, whether the
payload of subblocks 8..15 starts at a fixed half (split block) or right after subblocks 0..7, and for
uncompressed subblocks where their bytes sit in the linear picture (subblock order, row offset).
"""
import sys, struct, collections

afbc = open(sys.argv[1], 'rb').read()
nv12 = open(sys.argv[2], 'rb').read()
W, H = int(sys.argv[3]), int(sys.argv[4])
TOP = int(sys.argv[5]) if len(sys.argv) > 5 else 4
bw = (W + 15) // 16
bh = (H + TOP + 15) // 16
nb = bw * bh
print(f"frame {W}x{H}, top crop {TOP}: {bw}x{bh} = {nb} superblocks, header array {nb*16:#x}, dump {len(afbc)} bytes")

def hdr(i):
    b = afbc[i*16:(i+1)*16]
    off = struct.unpack_from('<I', b, 0)[0]
    bits = int.from_bytes(b[4:16], 'little')
    sizes = [(bits >> (6*k)) & 63 for k in range(16)]
    return off, sizes

offs = []
size_hist = collections.Counter()
for i in range(nb):
    off, sizes = hdr(i)
    offs.append(off)
    size_hist.update(sizes)
print("first offsets:", [hex(o) for o in offs[:6]])
d = [offs[i+1]-offs[i] for i in range(min(nb-1, 2000))]
print("offset deltas (first 2000):", collections.Counter(d).most_common(5))
print("size field histogram (top 12):", size_hist.most_common(12))

# split test on blocks whose total payload is small: where do non-zero bytes sit?
def body(i):
    o = offs[i]
    return afbc[o:o+384]

def real(s):
    return 24 if s == 1 else s

split_votes = collections.Counter()
for i in range(0, nb, 7):
    off, sizes = hdr(i)
    if off == 0 or off + 384 > len(afbc):
        continue
    s8 = sum(real(s) for s in sizes[:8])
    s16 = sum(real(s) for s in sizes)
    b = body(i)
    if s8 >= 192 or s16 - s8 == 0:
        continue
    gap = b[s8:192]
    at_half = b[192:192+8]
    after8 = b[s8:s8+8]
    if any(gap) and not any(b[s16:]):
        split_votes['contiguous (no split)'] += 1
    elif not any(gap) and any(at_half):
        split_votes['split (2nd half at 192)'] += 1
    else:
        split_votes['unclear'] += 1
print("split test:", dict(split_votes))

# uncompressed subblocks: try to find their 16 luma bytes in the linear picture near the superblock
Y = nv12[:W*H]
def luma(x, y):
    if 0 <= x < W and 0 <= y < H:
        return Y[y*W + x]
    return None

found = collections.Counter()
checked = 0
for i in range(0, nb, 3):
    off, sizes = hdr(i)
    if 1 not in sizes or off == 0:
        continue
    bx, by = (i % bw) * 16, (i // bw) * 16
    b = body(i)
    # assume no split: subblock k starts at sum of earlier sizes
    pos = 0
    for k, s in enumerate(sizes):
        if s == 1:
            chunk = b[pos:pos+16]
            for sy in range(0, 16, 4):
                for sx in range(0, 16, 4):
                    for dy in (-TOP, 0):
                        ok = True
                        for r in range(4):
                            for c in range(4):
                                v = luma(bx+sx+c, by+sy+r+dy)
                                if v is None or v != chunk[r*4+c]:
                                    ok = False; break
                            if not ok: break
                        if ok:
                            found[(k, sx//4, sy//4, dy)] += 1
            checked += 1
        pos += real(s)
    if checked > 400:
        break
print("uncompressed subblocks checked:", checked)
for (k, sx, sy, dy), n in sorted(found.items()):
    print(f"  subblock {k:2d} -> 4x4 at ({sx},{sy}) row shift {dy}: {n}")

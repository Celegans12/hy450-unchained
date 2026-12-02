"""Minimal, dependency-free reader for an Android A/B payload.bin manifest.
Prints each partition the update touches, its new size/hash, op counts by type,
and dynamic-partition groups. Reads only; never extracts or executes anything."""
import struct, sys, zipfile, hashlib, collections

OPS = {0:'REPLACE',1:'REPLACE_BZ',2:'MOVE',3:'BSDIFF',4:'SOURCE_COPY',5:'SOURCE_BSDIFF',
       6:'ZERO',7:'DISCARD',8:'REPLACE_XZ',9:'PUFFDIFF',10:'BROTLI_BSDIFF',11:'ZUCCHINI',
       12:'LZ4DIFF_BSDIFF',13:'LZ4DIFF_PUFFDIFF'}

def varint(b, i):
    r = s = 0
    while True:
        c = b[i]; i += 1; r |= (c & 0x7f) << s; s += 7
        if c < 0x80: return r, i

def fields(b):
    i = 0; out = []
    while i < len(b):
        k, i = varint(b, i); f, t = k >> 3, k & 7
        if t == 0: v, i = varint(b, i)
        elif t == 1: v = b[i:i+8]; i += 8
        elif t == 5: v = b[i:i+4]; i += 4
        elif t == 2:
            n, i = varint(b, i); v = b[i:i+n]; i += n
        else: raise ValueError(f'wire type {t}')
        out.append((f, t, v))
    return out

def info(b):  # PartitionInfo: 1 size, 2 hash
    d = {f: v for f, t, v in fields(b)}
    return d.get(1), (d.get(2) or b'').hex()

zf = zipfile.ZipFile(sys.argv[1])
with zf.open('payload.bin') as p:
    hdr = p.read(24)
    magic, ver, msize, sigsize = struct.unpack('>4sQQI', hdr)
    print('magic', magic, 'version', ver, 'manifest', msize)
    man = p.read(msize)

for f, t, v in fields(man):
    if f == 13:  # PartitionUpdate
        name = None; ops = collections.Counter(); new = old = (None, '')
        for pf, pt, pv in fields(v):
            if pf == 1: name = pv.decode()
            elif pf == 8: ops[OPS.get({ff: vv for ff, tt, vv in fields(pv)}.get(1, 0), '?')] += 1
            elif pf == 7: new = info(pv)
            elif pf == 6: old = info(pv)
        print(f'PARTITION {name:20s} old_size={old[0]} new_size={new[0]} new_sha256={new[1][:16]}.. ops={dict(ops)}')
    elif f == 3: print('block_size', v)
    elif f == 12: print('minor_version', v)
    elif f == 14: print('max_timestamp', v)
    elif f == 15:  # DynamicPartitionMetadata
        for gf, gt, gv in fields(v):
            if gf == 1:
                g = {}
                for a, b_, c in fields(gv):
                    g.setdefault(a, []).append(c.decode() if b_ == 2 else c)
                print('DYN_GROUP', g)
            elif gf == 2: print('snapshot_enabled(VAB)', gv)

"""Verify rebuilt dynamic partitions: compute the dm-verity hash tree root over the
filesystem data region (as declared in the payload) and look it up in the new,
already hash-verified vbmeta images.
usage: python3 verify_verity.py update.zip newdir"""
import sys, zipfile, struct, hashlib, os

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
        else:
            n, i = varint(b, i); v = b[i:i+n]; i += n
        out.append((f, t, v))
    return out
def ext(b):
    d = {f: v for f, t, v in fields(b)}; return d.get(1, 0), d.get(2, 0)

BS = 4096
zpath, newdir = sys.argv[1], sys.argv[2]
p = zipfile.ZipFile(zpath).open('payload.bin').read()
_, _, msize, _ = struct.unpack('>4sQQI', p[:24])
vb = b''.join(open(os.path.join(newdir, n + '.img'), 'rb').read()
              for n in ('vbmeta', 'vbmeta_system', 'vbmeta_vendor'))
allok = True
for f, t, v in fields(p[24:24+msize]):
    if f != 13: continue
    d = {}
    for a, _, x in fields(v): d.setdefault(a, x)
    name = d[1].decode()
    if 10 not in d: continue
    ds, dn = ext(d[10]); hs, hn = ext(d[11]); alg = d.get(12, b'sha256').decode(); salt = d.get(13, b'')
    with open(os.path.join(newdir, name + '.img'), 'rb') as fh:
        fh.seek(ds * BS); data = fh.read(dn * BS)
    level = [hashlib.new(alg, salt + data[i:i+BS]).digest() for i in range(0, len(data), BS)]
    while True:
        blob = b''.join(level)
        blob = blob.ljust(-(-len(blob) // BS) * BS, b'\0')
        if len(blob) == BS:
            root = hashlib.new(alg, salt + blob).digest(); break
        level = [hashlib.new(alg, salt + blob[i:i+BS]).digest() for i in range(0, len(blob), BS)]
    found = root in vb
    allok &= found
    print(f'{name}: alg={alg} salt={salt.hex()[:16]} data blocks {dn}, verity root {root.hex()} {"MATCHES signed vbmeta" if found else "NOT FOUND in vbmeta"}')
print('FILESYSTEMS VERIFIED' if allok else 'VERIFY FAILED')

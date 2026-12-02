"""Apply an incremental A/B payload to backed-up source partitions on a PC.
Verifies each source partition against the payload's expected old hash and each
rebuilt partition against the payload's expected new hash.
usage: python3 apply_payload.py update.zip outdir name=oldimage [name=oldimage ...]"""
import sys, zipfile, struct, os, lzma, bz2, hashlib, subprocess, tempfile, collections

TOOLS = os.path.expanduser('~/ota-tools')
BSPATCH = f'{TOOLS}/bsdiff/bspatch'
PUFFIN = f'{TOOLS}/puffin/puffin'
BS = 4096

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
    d = {f: v for f, t, v in fields(b)}
    return d.get(1, 0), d.get(2, 0)
def pinfo(b):
    d = {f: v for f, t, v in fields(b)}
    return d.get(1), d.get(2, b'')
def sha_file(path, size):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        left = size
        while left:
            c = f.read(min(left, 8 << 20))
            if not c: break
            h.update(c); left -= len(c)
    return h.digest()

zpath, outdir = sys.argv[1], sys.argv[2]
olds = dict(a.split('=', 1) for a in sys.argv[3:])
os.makedirs(outdir, exist_ok=True)
p = zipfile.ZipFile(zpath).open('payload.bin').read()
_, ver, msize, sig = struct.unpack('>4sQQI', p[:24]); base = 24 + msize + sig
tmp = tempfile.mkdtemp()
ok = True
for f, t, v in fields(p[24:24+msize]):
    if f != 13: continue
    d = fields(v)
    name = next(x for a, _, x in d if a == 1).decode()
    old_sz, old_h = pinfo(next((x for a, _, x in d if a == 6), b''))
    new_sz, new_h = pinfo(next(x for a, _, x in d if a == 7))
    src = olds.get(name)
    if old_sz:
        if not src:
            print(f'{name}: SKIP (no source image given)'); continue
        got = sha_file(src, old_sz)
        print(f'{name}: source hash {"OK" if got == old_h else "MISMATCH"}', flush=True)
        if got != old_h: ok = False; continue
    out_path = os.path.join(outdir, name + '.img')
    with open(out_path, 'wb') as o: o.truncate(new_sz)
    sf = open(src, 'rb') if src else None
    of = open(out_path, 'r+b')
    counts = collections.Counter()
    for a, _, opb in d:
        if a != 8: continue
        o = collections.defaultdict(list)
        for k, _, x in fields(opb): o[k].append(x)
        typ = o[1][0] if 1 in o else 0
        se = [ext(x) for x in o[4]]; de = [ext(x) for x in o[6]]
        data = p[base + o[2][0]: base + o[2][0] + o[3][0]] if 3 in o and o[3][0] else b''
        def read_src():
            buf = bytearray()
            for s, n in se:
                sf.seek(s * BS); buf += sf.read(n * BS)
            return bytes(buf[:o[5][0]]) if 5 in o else bytes(buf)
        def write_dst(buf):
            pos = 0
            for s, n in de:
                chunk = buf[pos:pos + n * BS]; pos += n * BS
                of.seek(s * BS); of.write(chunk.ljust(n * BS, b'\0'))
        if typ in (0, 1, 8):
            write_dst(data if typ == 0 else bz2.decompress(data) if typ == 1 else lzma.decompress(data))
        elif typ in (6, 7):
            write_dst(b'\0' * sum(n for _, n in de) * BS)
        elif typ == 4:
            write_dst(read_src())
        elif typ in (3, 5, 9, 10):
            fi, fo, fp = (os.path.join(tmp, x) for x in ('in', 'out', 'patch'))
            open(fi, 'wb').write(read_src()); open(fp, 'wb').write(data)
            if typ == 9:
                cmd = [PUFFIN, '--operation=puffpatch', f'--src_file={fi}', f'--dst_file={fo}', f'--patch_file={fp}']
            else:
                cmd = [BSPATCH, fi, fo, fp]
            subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            write_dst(open(fo, 'rb').read())
        else:
            raise SystemExit(f'{name}: unsupported op {typ}')
        counts[typ] += 1
    of.close()
    if sf: sf.close()
    got = sha_file(out_path, new_sz)
    good = got == new_h
    ok &= good
    print(f'{name}: rebuilt {new_sz} bytes, ops {dict(counts)}, new hash {"VERIFIED" if good else "MISMATCH"}', flush=True)
print('ALL VERIFIED' if ok else 'SOME FAILED')

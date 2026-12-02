"""For each partition in an incremental payload, list source blocks read by DIFF ops
(BSDIFF/BROTLI_BSDIFF/PUFFDIFF/ZUCCHINI...) -> files that were modified, and write
debugfs command files to map those blocks to paths. Also dumps REPLACE data blobs.
usage: python -I ota_changed_blocks.py update.zip outdir"""
import sys, zipfile, struct, os, lzma, bz2, json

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
def extent(b):
    d = {f: v for f, t, v in fields(b)}
    return d.get(1, 0), d.get(2, 0)

DIFF = {3, 5, 9, 10, 11, 12, 13}; REPL = {0, 1, 8}
zpath, outdir = sys.argv[1], sys.argv[2]
os.makedirs(outdir, exist_ok=True)
p = zipfile.ZipFile(zpath).open('payload.bin').read()
_, _, msize, sig = struct.unpack('>4sQQI', p[:24]); base = 24 + msize + sig
summary = {}
for f, t, v in fields(p[24:24+msize]):
    if f != 13: continue
    d = fields(v); name = [x for a, _, x in d if a == 1][0].decode()
    diff_blocks = set(); repl_blocks = 0; repl_data = bytearray(); zero_blocks = 0
    for a, _, op in d:
        if a != 8: continue
        o = fields(op); typ = next((x for k, _, x in o if k == 1), 0)
        src = [extent(x) for k, _, x in o if k == 4]
        dst = [extent(x) for k, _, x in o if k == 6]
        if typ in DIFF:
            for s, n in src: diff_blocks.update(range(s, s + n))
        elif typ in REPL:
            repl_blocks += sum(n for _, n in dst)
            od = {k: x for k, _, x in o}
            blob = p[base + od.get(2, 0): base + od.get(2, 0) + od.get(3, 0)]
            try:
                repl_data += lzma.decompress(blob) if typ == 8 else bz2.decompress(blob) if typ == 1 else blob
            except Exception as e:
                print(name, 'decompress failed', e)
        elif typ == 6:
            zero_blocks += sum(n for _, n in dst)
    summary[name] = dict(diff_src_blocks=len(diff_blocks), replace_blocks=repl_blocks, zero_blocks=zero_blocks)
    if diff_blocks:
        # one representative block per contiguous run keeps debugfs fast
        runs = []; prev = None
        for b in sorted(diff_blocks):
            if prev is None or b != prev + 1: runs.append(b)
            prev = b
        with open(os.path.join(outdir, f'{name}.icheck'), 'w') as fh:
            for i in range(0, len(runs), 200):
                fh.write('icheck ' + ' '.join(map(str, runs[i:i+200])) + '\n')
    if repl_data:
        open(os.path.join(outdir, f'{name}.replace.bin'), 'wb').write(repl_data)
print(json.dumps(summary, indent=1))

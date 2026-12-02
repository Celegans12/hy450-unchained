#!/usr/bin/env python3
# Rebuild the mainline H713 device trees from the kernel patch series: keep only the diff sections for
# arch/arm64/boot/dts/allwinner/* and include/dt-bindings/*, apply in series order, report any failure.
import os, re, subprocess, shutil, sys
R = os.path.expanduser('~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel')
W = os.path.expanduser('~/tools/bsp/h713-dts')
shutil.rmtree(W, ignore_errors=True); os.makedirs(W)
KEEP = ('arch/arm64/boot/dts/allwinner/', 'include/dt-bindings/')

def sections(txt):
    """Split a patch into per-file sections; works with and without 'diff --git' headers."""
    lines = txt.splitlines(keepends=True)
    starts = []
    for i, l in enumerate(lines):
        if l.startswith('--- ') and i + 1 < len(lines) and lines[i + 1].startswith('+++ '):
            s = i - 1 if i > 0 and lines[i - 1].startswith('diff --git ') else i
            starts.append(s)
    out = []
    for k, s in enumerate(starts):
        e = starts[k + 1] if k + 1 < len(starts) else len(lines)
        body = lines[s:e]
        # drop trailing git signature / next-mail junk after the last hunk
        tgt = next(l for l in body if l.startswith('+++ '))[4:].split('\t')[0].strip()
        tgt = tgt[2:] if tgt.startswith('b/') else tgt
        out.append((tgt, ''.join(body)))
    return out
ok = bad = 0
for p in open(os.path.join(R, 'series')):
    p = p.strip()
    if not p or p.startswith('#') or not os.path.exists(os.path.join(R, p)): continue
    txt = open(os.path.join(R, p), errors='replace').read()
    sel = [b for t, b in sections(txt) if t.startswith(KEEP)]
    if not sel: continue
    r = subprocess.run(['patch', '-p1', '-N', '--no-backup-if-mismatch', '-r', '-'], cwd=W,
                       input=''.join(sel), text=True, capture_output=True)
    if r.returncode == 0: ok += 1
    else:
        bad += 1; print('FAIL', p, r.stdout.strip().splitlines()[-2:])
print('applied', ok, 'failed', bad)
for root, _, files in os.walk(W):
    for f in sorted(files): print(os.path.relpath(os.path.join(root, f), W))

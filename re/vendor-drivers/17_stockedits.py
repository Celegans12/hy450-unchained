#!/usr/bin/env python3
# Functions that DWARF puts in a vanilla-named file but that the vanilla 5.4.99 file does not contain
# = vendor additions inside stock files. Also counts per-file to rank the most-edited stock files.
import os, re, sys, collections
O = '<project>/re/vendor-drivers/out'
VAN = os.path.expanduser('~/kbuild/kdir')
P = '/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/'
vendor_set = set(open(f'{O}/cu_vendor_set.txt').read().split())
cur = None; per = collections.defaultdict(list)
for line in open(f'{O}/gdb/functions.txt', errors='replace'):
    m = re.match(r'^File (.+):$', line.rstrip())
    if m:
        f = m.group(1)
        f = f[len(P):] if f.startswith(P) else (f[2:] if f.startswith('./') else f)
        cur = f; continue
    m = re.match(r'^(\d+):\s+(.*?)([A-Za-z_][A-Za-z0-9_]*)\(', line)
    if m and cur: per[cur].append((int(m.group(1)), m.group(3)))
cache = {}
out = collections.defaultdict(list)
for f, fns in per.items():
    if f in vendor_set or f.startswith('/') or not f.endswith('.c'): continue
    p = os.path.join(VAN, f)
    if not os.path.exists(p): continue
    src = open(p, errors='replace').read()
    for ln, name in fns:
        if not re.search(r'\b' + re.escape(name) + r'\b', src):
            out[f].append((ln, name))
with open(f'{O}/stock_edits.txt', 'w') as w:
    for f in sorted(out, key=lambda k: -len(out[k])):
        w.write(f'{f}\t{len(out[f])}\t' + ' '.join(f'{n}:{l}' for l, n in sorted(set(out[f]))) + '\n')
tot = sum(len(v) for v in out.values())
print('stock files with vendor-only functions:', len(out), 'functions:', tot)
for f in sorted(out, key=lambda k: -len(out[k]))[:45]:
    print(f'{len(out[f]):4d} {f}  e.g. ' + ' '.join(n for _, n in sorted(set(out[f]))[:4]))

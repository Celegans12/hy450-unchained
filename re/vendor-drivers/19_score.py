#!/usr/bin/env python3
# Score public BSP files against the vendor build: for every function DWARF knows in a vendor file (name + decl line),
# find its definition line in the public file. exact = same line; found = defined anywhere; offset drift shows edits.
import os, re, sys, collections, json
O = '<project>/re/vendor-drivers/out'
P = '/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/'
TREES = {'gk': os.path.expanduser('~/tools/bsp/gk'), 'd1': os.path.expanduser('~/tools/bsp/d1'), 'v821': os.path.expanduser('~/tools/bsp/v821')}
vendor_set = set(open(f'{O}/cu_vendor_set.txt').read().split())
MACRO = re.compile(r'^@?(__kstrtab_|__kstrtabns_|__ksymtab_|__initcall_|__exitcall_|__UNIQUE_ID_|__of_table_|__mach_desc_|__cpu_method_of_table|__setup_|__param_|dev_attr_|class_attr_|driver_attr_|bus_attr_|__earlycon_)|_(driver|client|module)_(init|exit)$')
per = collections.defaultdict(dict)
cur = None
for line in open(f'{O}/gdb/functions.txt', errors='replace'):
    m = re.match(r'^File (.+):$', line.rstrip())
    if m:
        f = m.group(1); cur = f[len(P):] if f.startswith(P) else None; continue
    m = re.match(r'^(\d+):\s+(.*?)([A-Za-z_][A-Za-z0-9_]*)\(', line)
    if m and cur in vendor_set and not MACRO.search(m.group(3)): per[cur].setdefault(m.group(3), int(m.group(1)))
# also data symbols (tables) with lines
for l in open(f'{O}/vendor_data.tsv'):
    f, ln, n, a = l.rstrip('\n').split('\t')
    if '.' not in n and not MACRO.search('@'+n): per[f].setdefault('@' + n, int(ln))

def find_defs(path):
    d = {}
    lines = open(path, errors='replace').read().split('\n')
    for i, s in enumerate(lines, 1):
        for m in re.finditer(r'\b([A-Za-z_][A-Za-z0-9_]*)\s*(\(|\[|=|;)', s):
            n = m.group(1)
            if n in ('if', 'for', 'while', 'switch', 'return', 'sizeof'): continue
            d.setdefault(n, []).append(i)
    return d, len(lines)

def locate(tree, f):
    p = os.path.join(tree, f)
    if os.path.exists(p): return p
    b = os.path.basename(f)
    for root, _, files in os.walk(tree):
        if b in files and '.git' not in root: return os.path.join(root, b)
    return None

rows = []
for f in sorted(per):
    syms = per[f]; best = None
    for tn, tree in TREES.items():
        p = locate(tree, f)
        if not p: continue
        defs, nl = find_defs(p)
        exact = found = 0; offs = []; missing = []
        for n, ln in syms.items():
            key = n.lstrip('@'); cand = defs.get(key)
            if not cand: missing.append(n); continue
            found += 1
            near = min(cand, key=lambda x: abs(x - ln)); offs.append(near - ln)
            if near == ln: exact += 1
        sc = (exact, found)
        if best is None or sc > best[0]:
            med = sorted(offs)[len(offs)//2] if offs else None
            best = (sc, tn, os.path.relpath(p, tree), exact, found, len(syms), med, missing)
    if best:
        _, tn, rp, ex, fo, tot, med, miss = best
        rows.append((f, tn, rp, ex, fo, tot, med, miss))
    else:
        rows.append((f, '-', '-', 0, 0, len(syms), None, []))
with open(f'{O}/bsp_score.tsv', 'w') as w:
    w.write('file\ttree\tpublic_path\texact_line\tfound\ttotal\tmedian_offset\tmissing_in_public\n')
    for r in rows:
        w.write('\t'.join(map(str, r[:7])) + '\t' + ' '.join(r[7][:40]) + '\n')
def cls(r):
    f, tn, rp, ex, fo, tot, med, miss = r
    if tn == '-' or tot == 0: return 'none'
    if ex / tot >= 0.9: return 'line-exact'
    if fo / tot >= 0.9: return 'same-code-shifted'
    if fo / tot >= 0.5: return 'partial'
    return 'weak'
c = collections.Counter(cls(r) for r in rows)
print(dict(c))
for r in rows:
    print(f'{cls(r):18s} {r[3]:4d}/{r[4]:4d}/{r[5]:4d} off={r[6]} {r[1]}:{r[2] if r[2]!=r[0] else "="}  {r[0]}' + (f'  missing: {" ".join(r[7][:6])}' if r[7] and cls(r)!='none' else ''))

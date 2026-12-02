"""Classify each hunk of a unified diff against a tree by content, not position:
   added lines present + removed lines absent -> APPLIED; added absent + removed present -> MISSING; else MIXED.
usage: python -I 107_hunkscan.py <tree-root containing drivers/> <diff>..."""
import re, sys, os
root = sys.argv[1]
def norm(l): return re.sub(r'\s+', ' ', l.strip())
for path in sys.argv[2:]:
    txt = open(path, errors='replace').read().replace('\r', '')
    cur = None; hunks = []
    for line in txt.split('\n'):
        m = re.match(r'^\+\+\+ b/(.*)', line)
        if m:
            f = m.group(1); f = f[f.index('drivers/'):] if 'drivers/' in f else f; cur = f; continue
        if line.startswith('@@'):
            hunks.append({'file': cur, 'hdr': line, 'add': [], 'rem': []}); continue
        if not hunks or line.startswith(('---', 'diff ', 'index ')): continue
        if line.startswith('+'): hunks[-1]['add'].append(norm(line[1:]))
        elif line.startswith('-'): hunks[-1]['rem'].append(norm(line[1:]))
    print(f'##### {os.path.basename(path)}')
    srcs = {}
    for i, h in enumerate(hunks, 1):
        fp = os.path.join(root, h['file'])
        if fp not in srcs:
            srcs[fp] = set(norm(l) for l in open(fp, errors='replace').read().split('\n')) if os.path.exists(fp) else None
        s = srcs[fp]
        if s is None: print(f'  #{i} {h["file"]}: FILE NOT IN TREE'); continue
        sig = lambda ls: [l for l in ls if len(l) > 3 and l not in ('{', '}', '} else {', 'break;', 'return 0;', 'return;')]
        a, r = sig(h['add']), sig(h['rem'])
        ap = sum(l in s for l in a); rp = sum(l in s for l in r)
        st = ('APPLIED' if ap == len(a) and rp == 0 else 'MISSING' if ap == 0 and (rp == len(r) or not r) and a
              else 'APPLIED' if ap == len(a) else 'MIXED')
        print(f'  #{i} {h["file"].split("/midgard/")[-1]} {h["hdr"][:40]}  added {ap}/{len(a)} present, removed {rp}/{len(r)} still present -> {st}')
        if st != 'APPLIED':
            for l in a:
                if l not in s: print(f'      missing +: {l[:110]}')
            for l in r:
                if l in s: print(f'      still   -: {l[:110]}')

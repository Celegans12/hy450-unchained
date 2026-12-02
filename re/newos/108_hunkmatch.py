"""For each hunk: similarity of the OLD side (context+removed) and NEW side (context+added) to the best-matching
window of the target file. NEW clearly higher -> fix present; OLD higher -> fix missing.
usage: python -I 108_hunkmatch.py <tree-root> <diff>..."""
import re, sys, os, difflib
root = sys.argv[1]
def norm(l): return re.sub(r'\s+', ' ', l.strip())
def best(window, lines):
    n = len(window); best_r, best_i = 0.0, -1
    if n == 0: return 1.0, -1
    # anchor on lines equal to the window's most distinctive line to keep it fast
    cand = set()
    for w in sorted(window, key=len, reverse=True)[:3]:
        cand |= {i for i, l in enumerate(lines) if l == w}
    starts = set()
    for c in cand:
        for k in range(n): starts.add(max(0, c - k))
    if not starts: starts = range(0, max(1, len(lines) - n + 1), 1)
    for i in starts:
        r = difflib.SequenceMatcher(None, window, lines[i:i + n], autojunk=False).ratio()
        if r > best_r: best_r, best_i = r, i
    return best_r, best_i
for path in sys.argv[2:]:
    txt = open(path, errors='replace').read().replace('\r', '')
    cur = None; hunks = []
    for line in txt.split('\n'):
        m = re.match(r'^\+\+\+ b/(.*)', line)
        if m: f = m.group(1); cur = f[f.index('drivers/'):]; continue
        if line.startswith('@@'): hunks.append({'file': cur, 'old': [], 'new': []}); continue
        if not hunks or line.startswith(('---', 'diff ', 'index ', '\\')): continue
        t = norm(line[1:]) if line[:1] in '+- ' else None
        if t is None or t == '': continue
        if line[0] in ' -': hunks[-1]['old'].append(t)
        if line[0] in ' +': hunks[-1]['new'].append(t)
    print(f'##### {os.path.basename(path)}')
    cache = {}
    for i, h in enumerate(hunks, 1):
        fp = os.path.join(root, h['file'])
        if fp not in cache: cache[fp] = [norm(l) for l in open(fp, errors='replace').read().split('\n') if norm(l)]
        lines = cache[fp]
        ro, io = best(h['old'], lines); rn, inn = best(h['new'], lines)
        v = 'FIX PRESENT' if rn >= 0.98 or rn > ro + 0.05 else 'FIX MISSING' if ro > rn + 0.05 else 'UNCLEAR'
        print(f'  #{i:<2} {h["file"].split("/midgard/")[-1]:36s} old~{ro:.2f} new~{rn:.2f} -> {v}')

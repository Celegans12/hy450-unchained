"""Diff two normalized dumps (from 50_clk_dump.py): per symbol, show differing fields.
usage: 50_clk_diff.py vendor.txt other.txt"""
import sys, re

def load(fn):
    d = {}; order = []; cur = None
    for l in open(fn):
        l = l.rstrip('\n')
        if l.startswith('## '):
            cur = l.split()[1]; d[cur] = {'__type': ' '.join(l.split()[2:])}; order.append(cur); continue
        if ' = ' not in l or cur is None: continue
        k, v = l.split(' = ', 1)
        k = k[len(cur):] if k.startswith(cur) else k
        v = re.sub(r'__compound_literal\.\d+', 'CL', v)
        d[cur][k] = v
    return d, order

a, ao = load(sys.argv[1]); b, bo = load(sys.argv[2])
only_a = [s for s in ao if s not in b]; only_b = [s for s in bo if s not in a]
print('# only in vendor (%d): %s' % (len(only_a), ' '.join(only_a)))
print('# only in other  (%d): %s' % (len(only_b), ' '.join(only_b)))
nd = 0
for s in ao:
    if s not in b: continue
    x, y = a[s], b[s]
    diffs = [(k, x.get(k), y.get(k)) for k in list(dict.fromkeys(list(x) + list(y))) if x.get(k) != y.get(k)]
    if diffs:
        nd += 1; print('== %s' % s)
        for k, u, v in diffs: print('   %-50s vendor=%s  other=%s' % (k, u, v))
print('# symbols differing: %d of %d common' % (nd, len([s for s in ao if s in b])))

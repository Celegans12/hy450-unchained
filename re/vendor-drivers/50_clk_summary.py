"""One line per clock from a normalized dump: name type reg fields parents flags.
usage: 50_clk_summary.py dump.txt"""
import sys, re
from collections import OrderedDict
blocks = OrderedDict(); cur = None
for l in open(sys.argv[1]):
    l = l.rstrip('\n')
    if l.startswith('## '):
        cur = l.split()[1]; blocks[cur] = {'__t': l.split(' ', 2)[2]}; continue
    if ' = ' in l and cur:
        k, v = l.split(' = ', 1); blocks[cur][k[len(cur):]] = v
F = {1: 'RATE_GATE', 4: 'RATE_PARENT', 8: 'IGN_UNUSED', 64: 'NOCACHE', 128: 'NO_REPARENT', 1024: 'UNGATE', 2048: 'CRIT'}
for s, d in blocks.items():
    if 'hw.init->.name' not in ''.join(d) : continue
    g = lambda k: d.get(k, '')
    name = [v for k, v in d.items() if k.endswith('init->.name')][0]
    par = [v.strip("'&") for k, v in d.items() if re.search(r'init->parent_(names|hws)\[\d+\]$', k)]
    fl = int([v for k, v in d.items() if k.endswith('init->.flags')][0] or 0)
    fs = '|'.join(n for b, n in F.items() if fl & b) or '0'
    fld = []
    for k in ('.common.reg', '.enable', '.lock', '.n.shift', '.n.width', '.k.shift', '.k.width', '.m.shift', '.m.width', '.p.shift', '.p.width',
              '.div.shift', '.div.width', '.div.flags', '.mux.shift', '.mux.width', '.mult.shift', '.mult.width', '.fixed_post_div', '.common.features',
              '.mult', '.div', '.sdm.tuning_reg'):
        v = g(k)
        if v not in ('', '0', 'NULL'):
            try: v = hex(int(v)) if k in ('.common.reg', '.enable', '.lock', '.sdm.tuning_reg') else v
            except ValueError: pass
            fld.append('%s=%s' % (k.split('.')[-1] if not k.startswith('.common') else k[8:], v))
    print('%-22s %-10s %-60s P[%s] %s' % (name.strip("'"), d['__t'].replace('struct ', ''), ' '.join(fld), ','.join(par), fs))

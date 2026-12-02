"""Line map: vendor DWARF decl line vs public source decl line for each global.
usage: 50_clk_lines.py globals.txt public.c [renames 'a=b,c=d']"""
import sys, re
g = {}
for l in open(sys.argv[1]):
    m = re.match(r'line (\d+): (\S+) @', l)
    if m: g[m.group(2)] = int(m.group(1))
ren = dict(x.split('=') for x in sys.argv[3].split(',')) if len(sys.argv) > 3 and sys.argv[3] else {}
src = open(sys.argv[2]).read().split('\n')
p = {}
for i, l in enumerate(src, 1):
    m = re.match(r'\s*(?:static\s+)?(?:const\s+)?(?:struct\s+\w+\s+\*?|char\s+\*\s*const\s+|u32\s+|unsigned\s+\w+\s+|int\s+|[A-Z_0-9]+\()\s*(\w+)', l)
    if m and l.lstrip().startswith(('static', 'const', 'struct', 'SUNXI', 'CLK_', 'u32', 'int', 'unsigned')):
        n = m.group(1)
        n = ren.get(n, n)
        p.setdefault(n, i)
rows = []
for n, vl in sorted(g.items(), key=lambda x: x[1]):
    pl = p.get(n)
    rows.append((vl, pl, n))
prev = None
for vl, pl, n in rows:
    d = None if pl is None else vl - pl
    mark = '' if d == prev else '  <-- delta change'
    print('%5d %5s %+5s  %s%s' % (vl, pl if pl else '-', d if d is not None else '', n, mark))
    if d is not None: prev = d
print('# public-only:', ' '.join(n for n in p if n not in g))

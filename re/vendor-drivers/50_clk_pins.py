"""Generate the vendor sunxi_desc_pin table from the normalized stock dump, keeping the public
file's per-function comments and marking every difference.
usage: 50_clk_pins.py vendor_dump public.c table_sym out.txt summary.txt"""
import sys, re
from collections import OrderedDict

dump, pub, sym, out, summ = sys.argv[1:6]

# ---- vendor pins
V = OrderedDict()
for l in open(dump):
    m = re.match(r'%s\[(\d+)\]\.(.*?) = (.*)$' % re.escape(sym), l.rstrip('\n'))
    if not m: continue
    i, k, v = int(m.group(1)), m.group(2), m.group(3)
    p = V.setdefault(i, {'f': OrderedDict()})
    if k == 'pin.name': p['name'] = v.strip("'")
    elif k == 'variant': p['variant'] = int(v)
    else:
        fm = re.match(r'functions->\[(\d+)\]\.(\w+)', k)
        if fm:
            f = p['f'].setdefault(int(fm.group(1)), {})
            f[fm.group(2)] = v.strip("'") if v != 'NULL' else None
vp = OrderedDict()
for i, p in V.items():
    fl = [f for f in p['f'].values() if f.get('name')]
    vp[p['name']] = (p.get('variant', 0), fl)

# ---- public pins
src = open(pub).read()
P = OrderedDict()
for m in re.finditer(r'SUNXI_PIN\(SUNXI_PINCTRL_PIN\((\w), (\d+)\),(.*?)\)\),', src, re.S):
    name = 'P%s%s' % (m.group(1), m.group(2)); funcs = []
    for line in (m.group(3) + ')').split('\n'):
        fm = re.search(r'SUNXI_FUNCTION\((0x[0-9a-f]+), "([^"]*)"\)', line)
        im = re.search(r'SUNXI_FUNCTION_IRQ_BANK\((0x[0-9a-f]+), (\d+), (\d+)\)', line)
        cm = re.search(r'/\*(.*?)\*/', line)
        c = cm.group(1).strip() if cm else ''
        if fm: funcs.append((int(fm.group(1), 16), fm.group(2), c, None))
        elif im: funcs.append((int(im.group(1), 16), 'irq', c, (int(im.group(2)), int(im.group(3)))))
    P[name] = funcs

lines = []; S = []
for name, (var, fl) in vp.items():
    bank, num = name[1], int(name[2:])
    pf = P.get(name)
    note = ''
    if pf is None: note = '\t/* H713 vendor: new pin */'; S.append('%s: new pin' % name)
    lines.append('\tSUNXI_PIN(SUNXI_PINCTRL_PIN(%s, %d),%s' % (bank, num, note))
    pmap = {f[0]: f for f in (pf or [])}
    vmux = set(int(f['muxval']) for f in fl)
    for f in (pf or []):
        if f[0] not in vmux:
            lines.append('\t\t/* H713 vendor: removed SUNXI_FUNCTION(0x%x, "%s") */' % (f[0], f[1]))
            S.append('%s: - 0x%x %s' % (name, f[0], f[1]))
    for j, f in enumerate(fl):
        mux = int(f['muxval']); last = (j == len(fl) - 1)
        end = '),' if last else ','
        if f['name'] == 'irq':
            txt = 'SUNXI_FUNCTION_IRQ_BANK(0x%x, %s, %s)' % (mux, f['irqbank'], f['irqnum'])
        else:
            txt = 'SUNXI_FUNCTION(0x%x, "%s")' % (mux, f['name'])
        if f.get('variant') not in (None, '0'): txt += ' /* variant %s */' % f['variant']
        com = ''
        old = pmap.get(mux)
        if pf is not None:
            if f['name'] == 'io_disabled' and old is None:
                pass  # added on every pin, documented once in the header
            elif old is None:
                com = 'H713 vendor: new function'; S.append('%s: + 0x%x %s' % (name, mux, f['name']))
            elif old[1] != f['name']:
                com = 'H713 vendor: was "%s"' % old[1]; S.append('%s: 0x%x %s -> %s' % (name, mux, old[1], f['name']))
            elif f['name'] == 'irq' and old[3] != (int(f['irqbank']), int(f['irqnum'])):
                com = 'H713 vendor: was bank %d irq %d' % old[3]; S.append('%s: irq %s -> %s,%s' % (name, old[3], f['irqbank'], f['irqnum']))
        keep = old[2] if old is not None and old[1] == f['name'] else ''
        cs = '; '.join(x for x in (keep, com) if x)
        lines.append('\t\t%s%s%s' % (txt, end, ('\t\t/* %s */' % cs) if cs else ''))


for name in P:
    if name not in vp:
        lines.append('\t/* H713 vendor: pin %s removed */' % name); S.append('%s: pin removed' % name)
open(out, 'w').write('\n'.join(lines) + '\n')
open(summ, 'w').write('\n'.join(S) + '\n')
print(len(vp), 'vendor pins,', len(P), 'public pins,', len(S), 'differences')

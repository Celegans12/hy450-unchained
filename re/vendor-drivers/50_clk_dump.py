# gdb python: normalized dump of file-scope data objects (clocks, pin tables) for diffing.
# env: DUMP_SRC (basename .c for scope), DUMP_SYMS (file: one name per line), DUMP_NM (nm -S output of ELF),
#      DUMP_OUT (output file)
import gdb, os, bisect

src = os.environ['DUMP_SRC']; out = open(os.environ['DUMP_OUT'], 'w')
syms = [l.split()[0] for l in open(os.environ['DUMP_SYMS']) if l.strip()]
amap = {}; sizes = {}
for l in open(os.environ['DUMP_NM']):
    f = l.split()
    if len(f) < 3: continue
    try: a = int(f[0], 16)
    except ValueError: continue
    if len(f) == 4: sz = int(f[1], 16); t = f[2]; n = f[3]
    else: sz = 0; t = f[1]; n = f[2]
    if n.startswith('$') or t in 'Nn' or n.startswith('.L'): continue
    if a not in amap or (amap[a][0].startswith('__') and not n.startswith('__')): amap[a] = (n, sz)
addrs = sorted(amap)

def sym(a):
    if a == 0: return 'NULL'
    i = bisect.bisect_right(addrs, a) - 1
    if i < 0: return hex(a)
    n, sz = amap[addrs[i]]; off = a - addrs[i]
    if sz and off >= sz and off > 0x400: return hex(a)
    return n + ('+%d' % off if off else '')

def emit(p, v): out.write('%s = %s\n' % (p, v))

def walk(p, v, depth=0):
    t = v.type.strip_typedefs(); c = t.code
    if c in (gdb.TYPE_CODE_STRUCT, gdb.TYPE_CODE_UNION):
        for f in t.fields():
            if f.name is None: walk(p, v[f], depth); continue
            walk(p + '.' + f.name, v[f.name], depth)
    elif c == gdb.TYPE_CODE_ARRAY:
        lo, hi = t.range()
        if p.endswith('.hws'):   # flexible clk_hw_onecell_data.hws[]
            num = int(gdb.parse_and_eval("'%s'::%s.num" % (src, p.split('.')[0])))
            hi = num - 1
        et = t.target().strip_typedefs()
        if et.code == gdb.TYPE_CODE_INT and et.sizeof == 1 and t.target().unqualified().name in ('char',):
            try: emit(p, repr(v.string())); return
            except Exception: pass
        for i in range(lo, hi + 1): walk('%s[%d]' % (p, i), v[i], depth)
    elif c == gdb.TYPE_CODE_PTR:
        a = int(v); tt = t.target().strip_typedefs()
        if a == 0: emit(p, 'NULL'); return
        if tt.code == gdb.TYPE_CODE_INT and tt.sizeof == 1:
            try: emit(p, repr(v.string())); return
            except Exception: emit(p, sym(a)); return
        n = sym(a)
        if depth < 3 and (tt.name == 'clk_init_data' or (str(tt) == 'struct clk_init_data')):
            d = v.dereference(); walk(p + '->', d, depth + 1)
            np_ = int(d['num_parents'])
            for fld in ('parent_names', 'parent_hws', 'parent_data'):
                try: pv = d[fld]
                except Exception: continue
                if int(pv) == 0: continue
                for i in range(np_): walk('%s->%s[%d]' % (p, fld, i), pv[i], depth + 1)
            return
        if n.startswith('__compound_literal') and depth < 3:
            base = n.split('+')[0]; sz = amap[addrs[bisect.bisect_right(addrs, a) - 1]][1]
            esz = max(tt.sizeof, 1); cnt = sz // esz if sz else 1
            for i in range(cnt): walk('%s->[%d]' % (p, i), v[i], depth + 1)
            return
        emit(p, '&' + n)
    elif c == gdb.TYPE_CODE_FUNC:
        emit(p, sym(int(v.address)))
    else:
        try: emit(p, str(int(v)))
        except Exception: emit(p, str(v))

for s in syms:
    try: v = gdb.parse_and_eval("'%s'::%s" % (src, s))
    except gdb.error as e:
        out.write('%s = <ERR %s>\n' % (s, e)); continue
    out.write('## %s %s\n' % (s, v.type))
    walk(s, v)
out.close()

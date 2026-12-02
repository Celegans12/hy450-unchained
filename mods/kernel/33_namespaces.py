#!/usr/bin/env python3
"""List exported symbols that carry a symbol namespace in the stock vmlinux (5.4 ksymtab, PREL32
entries: value_offset, name_offset, namespace_offset) and write Module.symvers with namespaces.
usage: 33_namespaces.py <vmlinux> <crcs.txt> <out Module.symvers>"""
import sys, struct, subprocess

vm, crcf, out = sys.argv[1:4]
d = open(vm, 'rb').read()
secs = {}
for l in subprocess.run(['readelf', '-SW', vm], capture_output=True, text=True).stdout.splitlines():
    if ']' not in l:
        continue
    f = l.split(']', 1)[1].split()
    if len(f) >= 5 and f[0] != 'Name':
        try:
            secs[f[0]] = (int(f[2], 16), int(f[3], 16), int(f[4], 16))   # addr, off, size
        except ValueError:
            pass

def va2off(va):
    for a, o, s in secs.values():
        if a and a <= va < a + s:
            return o + va - a
    return None

def cstr(va):
    o = va2off(va)
    return d[o:d.index(b'\0', o)].decode() if o is not None else None

ns = {}
for sec in ('__ksymtab', '__ksymtab_gpl'):
    a, o, s = secs[sec]
    for i in range(0, s, 12):
        # ARM32 has no PREL32 ksymtab: struct kernel_symbol {value, name, namespace} are pointers
        _, np, nsp = struct.unpack('<III', d[o + i:o + i + 12])
        name = cstr(np)
        space = cstr(nsp) if nsp else None
        if name:
            ns[name] = (space, 'EXPORT_SYMBOL_GPL' if sec.endswith('gpl') else 'EXPORT_SYMBOL')

with open(out, 'w') as f:
    for l in open(crcf):
        crc, sym = l.split()
        space, kind = ns.get(sym, (None, 'EXPORT_SYMBOL'))
        f.write('%s\t%s\tvmlinux\t%s\t%s\n' % (crc, sym, kind, space or ''))
spaces = {}
for k, (sp, _) in ns.items():
    if sp:
        spaces.setdefault(sp, []).append(k)
print('exports parsed:', len(ns))
for sp, syms in sorted(spaces.items()):
    print(sp, len(syms), ' '.join(sorted(syms)[:12]))

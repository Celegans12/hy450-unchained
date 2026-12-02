#!/usr/bin/env python3
# Replace Ghidra literal-pool placeholders DAT_cXXXXXXX in decompiled files with what they point to:
#   *DAT_x  -> symbol            (pool word holds &symbol)
#   DAT_x   -> &symbol / "string" / &symbol+off
# Reads the vmlinux ELF sections directly; symbols from nm_l.txt + nm_l_data.txt (+ plain nm for the rest).
import re, struct, sys, os, bisect, subprocess
V = os.path.expanduser('~/ota-work/apctv/vmx/vmlinux')
O = '<project>/re/vendor-drivers/out'
data = open(V, 'rb').read()
# ELF32 section headers
e_shoff, = struct.unpack_from('<I', data, 0x20); e_shentsize, e_shnum = struct.unpack_from('<HH', data, 0x2e)
secs = []
for i in range(e_shnum):
    sh = struct.unpack_from('<10I', data, e_shoff + i * e_shentsize)
    typ, flags, addr, off, size = sh[1], sh[2], sh[3], sh[4], sh[5]
    if addr and typ != 8:  # skip NOBITS
        secs.append((addr, addr + size, off))
def rd(addr, n):
    for a0, a1, off in secs:
        if a0 <= addr and addr + n <= a1: return data[off + addr - a0: off + addr - a0 + n]
    return None
syms = {}
out = subprocess.run(['nm', '-n', '--defined-only', V], capture_output=True, text=True).stdout
for l in out.splitlines():
    p = l.split()
    if len(p) == 3 and not p[2].startswith('$'):
        syms.setdefault(int(p[0], 16), p[2])
addrs = sorted(syms)
def sym(v):
    i = bisect.bisect_right(addrs, v) - 1
    if i < 0: return None
    a = addrs[i]; off = v - a
    if off > 0x4000: return None
    return syms[a] + (f'+{off:#x}' if off else '')
def cstr(v):
    b = rd(v, 200)
    if not b: return None
    s = b.split(b'\0')[0]
    lvl = ''
    if s[:1] == b'\x01' and len(s) > 2: lvl, s = 'KERN_' + {b'0':'EMERG',b'1':'ALERT',b'2':'CRIT',b'3':'ERR',b'4':'WARNING',b'5':'NOTICE',b'6':'INFO',b'7':'DEBUG'}.get(s[1:2], 'LVL') + ' ', s[2:]
    if len(s) < 2 or any(c < 0x20 and c not in (9, 10) or c > 0x7e for c in s): return None
    if lvl: return '\x00' + lvl + s.decode().replace('\\', '\\\\').replace('\n', '\\n').replace('"', '\\"')
    return s.decode().replace('\\', '\\\\').replace('\n', '\\n').replace('"', '\\"')
def resolve(m):
    star, a = m.group(1), int(m.group(2), 16)
    w = rd(a, 4)
    if not w: return m.group(0)
    v = struct.unpack('<I', w)[0]
    s = sym(v)
    if star:
        return (s if s and '+' not in s else f'(*(&{s}))') if s else m.group(0)
    st = cstr(v)
    if st is not None and st.startswith('\x00'):   # printk format with KERN_ level
        lvl, rest = st[1:].split(' ', 1)
        return f'{lvl} "{rest}"'
    if s and s.startswith('__crc_'): s = None      # absolute CRC symbols are not addresses
    if st is not None and (not s or s.startswith('.L') or 'str' in (s or '') or s.startswith('$')):
        return f'"{st}"'
    if s: return f'&{s}'
    if st is not None: return f'"{st}"'
    return f'{v:#x}'
for f in sys.argv[1:]:
    t = open(f).read()
    n = len(re.findall(r'DAT_c[0-9a-f]{7}', t))
    t2 = re.sub(r'(\*)?_?DAT_(c[0-9a-f]{7})\b', resolve, t)
    # printk format strings start with KERN_ level "\001N": cstr() strips them
    open(f.replace('.c', '.resolved.c'), 'w').write(t2)
    print(f, 'DAT refs:', n, 'left:', len(re.findall(r'DAT_c[0-9a-f]{7}', t2)))

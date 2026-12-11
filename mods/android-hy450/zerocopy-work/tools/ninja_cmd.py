#!/usr/bin/env python3
"""Print the fully expanded clang command soong uses for one source file (read-only on the ninja files).

usage: ninja_cmd.py <out/soong dir> <product> <source path relative to the tree> [variant substring]
"""
import re
import subprocess
import sys

soong, product, src = sys.argv[1], sys.argv[2], sys.argv[3]
variant = sys.argv[4] if len(sys.argv) > 4 else 'android_vendor_arm64'

files = [f"{soong}/build.{product}.ninja"] + [f"{soong}/build.{product}.{i}.ninja" for i in range(10)]


def grep(pattern, fixed=True, maxn=50):
    out = []
    for f in files:
        try:
            r = subprocess.run(['grep', '-n', '-m', str(maxn), '-F' if fixed else '-E', pattern, f],
                               capture_output=True, text=True, errors='replace')
        except FileNotFoundError:
            continue
        for line in r.stdout.splitlines():
            n, _, text = line.partition(':')
            out.append((f, int(n), text))
    return out


def read_lines(f, start, count):
    r = subprocess.run(['sed', '-n', f'{start},{start + count}p', f], capture_output=True, text=True,
                       errors='replace')
    return r.stdout.split('\n')


# 1. the build statement: "g.cc.cc <src> |" with the variant in the object path two lines up
hits = [h for h in grep(f' {src} ') if 'g.cc.cc' in h[2]]
stmt = None
for f, n, _ in hits:
    lines = read_lines(f, n - 2, 14)
    head = ' '.join(lines[:3])
    if variant in head:
        stmt = (f, lines)
        break
if not stmt:
    sys.exit(f'no build statement for {src} ({variant})')

f, lines = stmt
local = {}
for l in lines[3:]:
    if not l.startswith('    '):
        break
    k, _, v = l.strip().partition(' = ')
    local[k] = v

cache = {}


def lookup(name):
    if name in local:
        return local[name]
    if name in cache:
        return cache[name]
    val = ''
    for ff, n, text in grep(f'{name} = ', maxn=5):
        if text.startswith(f'{name} = '):
            val = text[len(name) + 3:]
            # continuation lines end with ' $'
            if val.endswith('$'):
                more = read_lines(ff, n + 1, 200)
                parts = [val[:-1]]
                for m in more:
                    if m.endswith('$'):
                        parts.append(m.strip()[:-1])
                    else:
                        parts.append(m.strip())
                        break
                val = ' '.join(parts)
            break
    cache[name] = val
    return val


def expand(s, depth=0):
    if depth > 20:
        return s
    return re.sub(r'\$\{([^}]+)\}', lambda m: expand(lookup(m.group(1)), depth + 1), s).replace('$$', '$')


cc = expand(local.get('ccCmd', 'clang'))
flags = ' '.join(expand(local.get(k, '')) for k in ('cFlags', 'toolingCFlags', 'conlyFlags', 'cppFlags'))
print(cc)
print(flags)

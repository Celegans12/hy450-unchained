import re, sys, os
# Which kbase ioctl numbers used by the stock r20p0 blob are handled by a given kbase tree.
P = sys.argv[1]
root = os.path.normpath(os.path.join(P, '../../../../..'))
defs = {}
pat = re.compile(r'#define\s+(KBASE_IOCTL_\w+)\s*\\?\s*_IO\w*\(\s*KBASE_IOCTL_TYPE\s*,\s*(\d+)')
for d, _, fs in os.walk(root):
    if '/csf' in d:
        continue
    for fn in fs:
        if fn.endswith('.h'):
            t = open(os.path.join(d, fn), errors='ignore').read()
            for m in pat.finditer(t):
                defs[m.group(1)] = int(m.group(2))
src = open(os.path.join(P, 'mali_kbase_core_linux.c'), errors='ignore').read()
handled = {n for n in defs if re.search(r'case\s+' + n + r'\s*:', src)}
print('defs', len(defs), 'handled', len(handled))
for nr in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 13, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 27, 38]:
    names = [n for n, v in defs.items() if v == nr and n in handled]
    print(nr, names if names else 'NOT HANDLED')

"""Masked Mali product-model constants (id & 0xf00f) per blob, and the UK {11, minor} constant fed to the
version-check helper (mov wN,#0xb ... movk wN,#minor,lsl #16 within 10 lines, minor 0x10..0x3f).
usage: python -I 87_g52check2.py file.dis ..."""
import re, sys, collections
MODELS = {0x6000: 'G71 tMIx', 0x6001: 'G72 tHEx', 0x7000: 'G51 tSIx', 0x7001: 'G76 tNOx', 0x7002: 'G52 tGOx',
          0x7003: 'G31 tDVx', 0x9001: 'G57 tNAx', 0x9003: 'G57/G68 tODx', 0x9004: 'G310 tVAx', 0xa002: 'G710 tGRx'}
for path in sys.argv[1:]:
    cnt = collections.Counter(); uk = collections.Counter(); lines = open(path, errors='replace').read().splitlines()
    for i, l in enumerate(lines):
        for m in re.finditer(r'#0x([0-9a-f]+)\b', l):
            v = int(m.group(1), 16)
            if v in MODELS and ('cmp' in l or 'mov' in l): cnt[MODELS[v]] += 1
        m = re.search(r'\bmov\s+(w\d+), #0xb\s', l)
        if m:
            r = m.group(1)
            for j in range(i + 1, min(i + 11, len(lines))):
                k = re.search(r'movk\s+' + r + r', #0x([0-9a-f]+), lsl #16', lines[j])
                if k:
                    mn = int(k.group(1), 16)
                    if 0x10 <= mn <= 0x3f: uk['11.%d' % mn] += 1
                    break
    print(path.split('/')[-1], dict(cnt), 'UK candidates:', dict(uk))

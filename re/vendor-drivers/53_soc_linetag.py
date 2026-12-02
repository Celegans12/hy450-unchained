#!/usr/bin/env python3
# Insert "/* line N */" before the first line starting with each given prefix (skips if already tagged).
# usage: 53_soc_linetag.py file 'prefix=N' ...
import sys
f = sys.argv[1]
L = open(f).read().split('\n')
for arg in sys.argv[2:]:
    pre, n = arg.rsplit('=', 1)
    for i, l in enumerate(L):
        if l.startswith(pre):
            if i > 0 and L[i-1].startswith('/* line'):
                break
            L.insert(i, '/* line %s */' % n)
            break
    else:
        print('not found:', pre)
open(f, 'w').write('\n'.join(L))

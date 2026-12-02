"""Replace lines [a..b] (1-based, inclusive) of a file with the contents of another file.
usage: 50_clk_splice.py target a b newfile 'expected start of line a'"""
import sys
t, a, b, nf, exp = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5]
L = open(t).read().split('\n')
assert L[a - 1].startswith(exp), L[a - 1]
L[a - 1:b] = open(nf).read().rstrip('\n').split('\n')
open(t, 'w').write('\n'.join(L))
print('ok', len(L))

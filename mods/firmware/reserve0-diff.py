#!/usr/bin/env python3
"""Show which files differ between two Reserve0 images (FAT/ext). Falls back to byte ranges.
usage: reserve0-diff.py old.img new.img"""
import sys, subprocess, os, tempfile
a, b = sys.argv[1], sys.argv[2]
A, B = open(a, 'rb').read(), open(b, 'rb').read()
diffs = []
i = 0
while i < len(A):
    if A[i] != B[i]:
        j = i
        while j < len(A) and A[j] != B[j]:
            j += 1
        diffs.append((i, j))
        i = j
    i += 1
print('differing ranges:', len(diffs))
for s, e in diffs[:20]:
    ctx = max(0, s - 32)
    print(hex(s), e - s, 'old:', A[ctx:e + 16].replace(b'\0', b'.')[:120])
    print('        new:', B[ctx:e + 16].replace(b'\0', b'.')[:120])
print(subprocess.run(['file', a], capture_output=True, text=True).stdout)

"""Compare cpio header conventions of the stock 0523 ramdisk with Magisk's July ramdisk."""
import subprocess, sys
def load(path):
    b = open(path, 'rb').read()
    return b
def headers(c, n=6):
    out, p = [], 0
    while len(out) < 100000:
        h = c[p:p + 110]
        if h[:6] != b'070701': break
        f = [int(h[6 + 8 * i: 14 + 8 * i], 16) for i in range(13)]
        name = c[p + 110: p + 110 + f[11] - 1].decode()
        out.append((name, f))
        p = (p + 110 + f[11] + 3) & ~3; p = (p + f[6] + 3) & ~3
        if name == 'TRAILER!!!': break
    return out
s = headers(load(sys.argv[1])); m = headers(load(sys.argv[2]))
print('stock0523 first:', [(n, [hex(x) for x in f[:6]]) for n, f in s[:4]])
print('magiskJul first:', [(n, [hex(x) for x in f[:6]]) for n, f in m[:4]])
print('stock trailer:', s[-1][0], [hex(x) for x in s[-1][1]])
print('stock order (first 12):', [n for n, _ in s[:12]])
print('magisk order (first 12):', [n for n, _ in m[:12]])
sn = [n for n, _ in s]; print('stock names sorted?', sn[:-1] == sorted(sn[:-1]))
mn = [n for n, _ in m]; print('magisk names sorted?', mn[:-1] == sorted(mn[:-1]))
print('stock uid/gid/mtime/nlink distinct:', {(f[2], f[3], f[5], f[4]) for _, f in s[:-1]})
print('magisk uid/gid/mtime/nlink distinct:', {(f[2], f[3], f[5], f[4]) for _, f in m[:-1]})
print('stock ino range', min(f[0] for _, f in s[:-1]), max(f[0] for _, f in s[:-1]))

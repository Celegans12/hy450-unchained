#!/usr/bin/env python3
"""Reconstruct the original (pre-Magisk) boot image from a Magisk-patched header-v3 boot image.
Magisk keeps the original /init in .backup/init and lists files it added in .backup/.rmlist.
The original ramdisk is rebuilt in AOSP mkbootfs style (newc cpio, ino from 300000, mtime 0)
and compressed with `lz4 -l -12 --favor-decSpeed` (AOSP default). If the result is byte-exact,
its SHA-256 over the used image size equals the vbmeta 'boot' hash descriptor digest.
usage: unmagisk_boot.py magisk_boot.img out_boot.img [expected_digest_hex used_size]"""
import hashlib, lzma, struct, subprocess, sys

src, dst = sys.argv[1], sys.argv[2]
b = bytearray(open(src, 'rb').read())
ks, rs = struct.unpack_from('<II', b, 8)
PAGE = 4096
kpages = -(-ks // PAGE) * PAGE
rd_lz4 = bytes(b[PAGE + kpages: PAGE + kpages + rs])
cpio = subprocess.run(['lz4', '-dc'], input=rd_lz4, capture_output=True, check=True).stdout

def parse(c):
    out, p = [], 0
    while True:
        h = c[p:p + 110]; assert h[:6] == b'070701', h[:6]
        f = [int(h[6 + 8 * i: 14 + 8 * i], 16) for i in range(13)]
        namesize, filesize = f[11], f[6]
        name = c[p + 110: p + 110 + namesize - 1].decode()
        p = (p + 110 + namesize + 3) & ~3
        data = c[p: p + filesize]; p = (p + filesize + 3) & ~3
        if name == 'TRAILER!!!': return out
        out.append(dict(name=name, mode=f[1], uid=f[2], gid=f[3], nlink=f[4], mtime=f[5], data=data,
                        devmaj=f[7], devmin=f[8], rdevmaj=f[9], rdevmin=f[10]))

ents = parse(cpio)
by = {e['name']: e for e in ents}
rmlist = [x for x in by['.backup/.rmlist']['data'].split(b'\0') if x] if '.backup/.rmlist' in by else []
rm = set(x.decode() for x in rmlist)
print('rmlist:', sorted(rm))
orig = []
for e in ents:
    n = e['name']
    if n == '.backup' or n.startswith('.backup/') or n == 'overlay.d' or n.startswith('overlay.d/') or n in rm:
        continue
    if n == 'init' and '.backup/init' in by:
        e = dict(e, data=by['.backup/init']['data'], mode=by['.backup/init']['mode'])
    orig.append(e)
print(f'entries: magisk {len(ents)} -> original {len(orig)}')

def write(entries, ino_base=300000, mtime=0):
    o = bytearray()
    def hdr(i, e, name, size):
        fields = [ino_base + i, e['mode'], e['uid'], e['gid'], 1, mtime, size, 0, 0, 0, 0, len(name) + 1, 0]
        return b'070701' + b''.join(b'%08x' % x for x in fields)
    for i, e in enumerate(entries):
        nm = e['name'].encode(); o += hdr(i, e, nm, len(e['data'])) + nm + b'\0'
        while len(o) % 4: o += b'\0'
        o += e['data']
        while len(o) % 4: o += b'\0'
    t = b'TRAILER!!!'
    # AOSP mkbootfs trailer: next inode number and mode 0755 (verified against the stock 0523 ramdisk)
    o += b'070701' + b''.join(b'%08x' % x for x in [ino_base + len(entries), 0o755, 0, 0, 1, 0, 0, 0, 0, 0, 0, len(t) + 1, 0]) + t + b'\0'
    while len(o) % 256: o += b'\0'   # mkbootfs pads the archive to 256 bytes (verified on stock 0523)
    return bytes(o)

newcpio = write(orig)
lz = subprocess.run(['lz4', '-l', '-12', '--favor-decSpeed', '-c'], input=newcpio, capture_output=True, check=True).stdout
out = bytearray(b[:PAGE + kpages])
struct.pack_into('<I', out, 12, len(lz))
out += lz
while len(out) % PAGE: out += b'\0'
used = len(out)
out += b'\0' * (len(b) - len(out))
open(dst, 'wb').write(out)
print(f'ramdisk {rs} -> {len(lz)} bytes; used image size {used}')
if len(sys.argv) > 4:
    exp, usz = sys.argv[3], int(sys.argv[4])
    got = hashlib.sha256(bytes(out[:usz])).hexdigest()
    print('digest over', usz, ':', got, '==' if got == exp else '!=', exp)

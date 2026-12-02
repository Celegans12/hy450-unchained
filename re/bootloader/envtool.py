"""Allwinner U-Boot env as used on the HY450 (env.fex / env_a / env_b).

Layout (verified on env.fex and env_a.img):
  [0:4]       CRC32 (zlib/IEEE), little-endian, computed over bytes [4:0x20000]
  [4]         0x00 (flag-like byte; it IS included in the CRC)
  [5:...]     key=value NUL-separated strings, terminated by an empty string (double NUL), zero padded
  ENV_SIZE    0x20000 (128 KiB). The env_a/env_b partitions are 256 KiB; bytes past 0x20000 are ignored.

usage: envtool.py dump <env.img>
       envtool.py set <in.img> <out.img> KEY=VALUE [KEY=VALUE ...]   (KEY= with empty value deletes KEY)
Offline tool. Bytes past 0x20000 of <in.img> are copied unchanged.
"""
import struct
import sys
import zlib

SZ = 0x20000


def parse(b):
    stored = struct.unpack_from('<I', b, 0)[0]
    calc = zlib.crc32(b[4:SZ]) & 0xffffffff
    kv = [x for x in b[5:SZ].split(b'\x00\x00')[0].split(b'\x00') if x]
    return stored, calc, kv


def build(kv, lead, tail):
    body = lead + b'\x00'.join(kv) + b'\x00\x00'
    if len(body) > SZ - 4:
        sys.exit('env too large')
    body += b'\x00' * (SZ - 4 - len(body))
    return struct.pack('<I', zlib.crc32(body) & 0xffffffff) + body + tail


def main():
    cmd, src = sys.argv[1], sys.argv[2]
    b = open(src, 'rb').read()
    stored, calc, kv = parse(b)
    if cmd == 'dump':
        print('stored %08x calc %08x %s' % (stored, calc, 'OK' if stored == calc else 'MISMATCH'))
        for x in kv:
            print(x.decode('latin1'))
    elif cmd == 'set':
        d, order = {}, []
        for x in kv:
            k, _, v = x.partition(b'=')
            d[k] = v
            order.append(k)
        for a in sys.argv[4:]:
            k, _, v = a.encode().partition(b'=')
            if v:
                if k not in d:
                    order.append(k)
                d[k] = v
            else:
                d.pop(k, None)
        out = build([k + b'=' + d[k] for k in order if k in d], b[4:5], b[SZ:])
        open(sys.argv[3], 'wb').write(out)
        print('wrote', sys.argv[3], 'crc %08x' % struct.unpack_from('<I', out)[0])


if __name__ == '__main__':
    main()

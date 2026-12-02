"""Rename an APK's manifest package by rewriting the binary AndroidManifest.xml string pool.
Replaces every string starting with OLD by NEW + rest. resources.arsc is left untouched
(same as aapt --rename-manifest-package). Old signatures are dropped; re-sign afterwards.
usage: python3 repack.py in.apk out-unsigned.apk OLD NEW"""
import struct, sys, zipfile

src, dst, OLD, NEW = sys.argv[1:5]

def read_pool(b, off):
    typ, hsz, size = struct.unpack_from('<HHI', b, off)
    assert typ == 0x0001, hex(typ)
    scount, stcount, flags, sstart, ststart = struct.unpack_from('<IIIII', b, off + 8)
    utf8 = bool(flags & 0x100)
    offs = struct.unpack_from(f'<{scount}I', b, off + hsz)
    base = off + sstart
    strs = []
    for o in offs:
        p = base + o
        if utf8:
            n = b[p]; p += 1
            if n & 0x80: p += 1
            bl = b[p]; p += 1
            if bl & 0x80: bl = ((bl & 0x7f) << 8) | b[p]; p += 1
            strs.append(b[p:p + bl].decode('utf-8'))
        else:
            n = struct.unpack_from('<H', b, p)[0]; p += 2
            if n & 0x8000:
                n = ((n & 0x7fff) << 16) | struct.unpack_from('<H', b, p)[0]; p += 2
            strs.append(b[p:p + 2 * n].decode('utf-16-le'))
    styles = b[off + ststart: off + size] if stcount else b''
    style_offs = b[off + hsz + 4 * scount: off + hsz + 4 * scount + 4 * stcount]
    return dict(size=size, hsz=hsz, flags=flags, utf8=utf8, strs=strs, stcount=stcount,
                styles=styles, style_offs=style_offs)

def build_pool(p):
    data = bytearray(); offs = []
    for s in p['strs']:
        offs.append(len(data))
        if p['utf8']:
            e = s.encode('utf-8'); n = len(s)
            data += (bytes([0x80 | (n >> 8), n & 0xff]) if n > 0x7f else bytes([n]))
            data += (bytes([0x80 | (len(e) >> 8), len(e) & 0xff]) if len(e) > 0x7f else bytes([len(e)]))
            data += e + b'\0'
        else:
            e = s.encode('utf-16-le'); n = len(s)
            data += (struct.pack('<HH', 0x8000 | (n >> 16), n & 0xffff) if n > 0x7fff else struct.pack('<H', n))
            data += e + b'\0\0'
    while len(data) % 4: data += b'\0'
    hsz = 28
    sstart = hsz + 4 * len(offs) + len(p['style_offs'])
    ststart = (sstart + len(data)) if p['stcount'] else 0
    body = struct.pack(f'<{len(offs)}I', *offs) + p['style_offs'] + bytes(data) + p['styles']
    size = hsz + len(body)
    head = struct.pack('<HHIIIIII', 0x0001, hsz, size, len(offs), p['stcount'], p['flags'], sstart, ststart)
    return head + body

zin = zipfile.ZipFile(src)
m = zin.read('AndroidManifest.xml')
typ, hsz, total = struct.unpack_from('<HHI', m, 0)
assert typ == 0x0003
pool = read_pool(m, hsz)
changed = 0
for i, s in enumerate(pool['strs']):
    if s.startswith(OLD):
        pool['strs'][i] = NEW + s[len(OLD):]; changed += 1
newpool = build_pool(pool)
rest = m[hsz + pool['size']:]
newm = struct.pack('<HHI', 0x0003, hsz, hsz + len(newpool) + len(rest)) + newpool + rest
print(f'manifest strings rewritten: {changed}; manifest {len(m)} -> {len(newm)} bytes')

def patch_arsc(a):
    """Rename the fixed-width package name fields (ResTable_package and its LIBRARY entries)."""
    a = bytearray(a)
    old16 = OLD.encode('utf-16-le'); new16 = NEW.encode('utf-16-le').ljust(256, b'\0')
    typ, hsz, size = struct.unpack_from('<HHI', a, 0)
    assert typ == 0x0002, hex(typ)
    n = 0
    off = hsz
    while off < size:
        ctyp, chsz, csize = struct.unpack_from('<HHI', a, off)
        if ctyp == 0x0200:  # RES_TABLE_PACKAGE_TYPE: header, id u32, name char16[128]
            name = bytes(a[off + 12: off + 12 + 256])
            if name.startswith(old16) and name[len(old16):len(old16) + 2] == b'\0\0':
                a[off + 12: off + 12 + 256] = new16; n += 1
            p = off + chsz
            while p < off + csize:  # sub-chunks: look for LIBRARY (0x0203)
                styp, shsz, ssize = struct.unpack_from('<HHI', a, p)
                if ssize == 0: break
                if styp == 0x0203:
                    count = struct.unpack_from('<I', a, p + 8)[0]
                    for k in range(count):
                        e = p + shsz + k * 260 + 4
                        if bytes(a[e:e + len(old16) + 2]) == old16 + b'\0\0':
                            a[e:e + 256] = new16; n += 1
                p += ssize
        off += csize
    print(f'resources.arsc package-name fields renamed: {n}')
    return bytes(a)

newarsc = patch_arsc(zin.read('resources.arsc'))

skip = lambda n: n.startswith('META-INF/') and (n.endswith(('.SF', '.RSA', '.DSA', '.EC')) or n == 'META-INF/MANIFEST.MF') \
                 or n in ('stamp-cert-sha256',)
with zipfile.ZipFile(dst, 'w') as zout:
    for info in zin.infolist():
        if skip(info.filename):
            print('dropped', info.filename); continue
        data = newm if info.filename == 'AndroidManifest.xml' else \
               newarsc if info.filename == 'resources.arsc' else zin.read(info.filename)
        zi = zipfile.ZipInfo(info.filename, date_time=info.date_time)
        zi.compress_type = info.compress_type
        zi.external_attr = info.external_attr
        zout.writestr(zi, data)
print('written', dst)

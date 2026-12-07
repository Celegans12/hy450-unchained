#!/usr/bin/env python3
# Extract this unit's own HDCP 2.2 receiver key (hdcpkeyV22) as the hdmirx driver's hy310-hdcp22.bin, with the
# layout checks of installer/h713/hdcpitems.py. Prints only lengths/flags/a fingerprint, never key bytes.
import sys, struct, hashlib
img, out = sys.argv[1], sys.argv[2]
f = open(img, 'rb'); f.seek(12288 * 512); region = f.read(2048 * 512)
keys = []
for off in range(0, len(region), 4096):
    s = region[off:off + 4096]
    if struct.unpack_from('<I', s, 0)[0] != 0x17253948: continue
    if s[8:0x48].split(b'\0')[0] != b'hdcpkeyV22': continue
    outer = struct.unpack_from('<I', s, 0x60)[0]; p = s[0x64:0x64 + outer]
    inner_name = p[:0x40].split(b'\0')[0]; inner = struct.unpack_from('<I', p, 0x40)[0]; flags = struct.unpack_from('<I', p, 0x44)[0]
    assert outer == 988 and inner == 912 and inner_name == b'hdcpkeyV22', (outer, inner, inner_name)
    keys.append(bytes(p[0x4C:0x4C + 912]))
    print("slot @0x%x: outer %d, inner %d, flags 0x%08x" % (off, outer, inner, flags))
assert keys and all(k == keys[0] for k in keys), "copies differ"
open(out, 'wb').write(keys[0])
print("written %d B, sha256 %s..." % (len(keys[0]), hashlib.sha256(keys[0]).hexdigest()[:12]))

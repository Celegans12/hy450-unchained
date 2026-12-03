#!/usr/bin/env python3
"""Prepare the Rockchip g15p0 libGLES_mali.so for the HY450 (local only; the blob is never published).

One change: the dynamic NEEDED entry "android.hardware.graphics.mapper@4.0.so" becomes our adapter
"libhy450_mapper4.so" (shorter, written in place in .dynstr, rest NUL-padded). The adapter links the real
mapper@4.0 library and only provides IMapper::getService() for Android 17, which has no hwservicemanager.
Checks: the old string occurs exactly once, inside .dynstr, as a whole NUL-terminated string, and it is a
NEEDED entry. Usage: 166_mali_blob_prep.py <in.so> <out.so>
"""
import hashlib, struct, sys

OLD = b"android.hardware.graphics.mapper@4.0.so"
NEW = b"libhy450_mapper4.so"

def main(src, dst):
    data = bytearray(open(src, "rb").read())
    assert data[:4] == b"\x7fELF" and data[4] == 2 and data[5] == 1, "not ELF64 LE"
    shoff, = struct.unpack_from("<Q", data, 0x28)
    shentsize, shnum, shstrndx = struct.unpack_from("<HHH", data, 0x3A)
    secs = []
    for i in range(shnum):
        name, typ, flags, addr, off, size, link, info, align, entsize = struct.unpack_from("<IIQQQQIIQQ", data, shoff + i * shentsize)
        secs.append((name, typ, off, size, link))
    shstr = secs[shstrndx]
    def secname(s):
        o = shstr[2] + s[0]
        return bytes(data[o:data.index(b"\0", o)]).decode()
    dynamic = [s for s in secs if s[1] == 6]
    assert len(dynamic) == 1, "expected one SHT_DYNAMIC"
    dyn = dynamic[0]
    dynstr = secs[dyn[4]]
    assert secname(dynstr) == ".dynstr"
    hits = [i for i in range(len(data)) if data.startswith(OLD, i)]
    assert len(hits) == 1, f"old name occurs {len(hits)} times"
    pos = hits[0]
    assert dynstr[2] <= pos < dynstr[2] + dynstr[3], "old name not in .dynstr"
    assert data[pos - 1] == 0 and data[pos + len(OLD)] == 0, "not a whole string"
    stroff = pos - dynstr[2]
    needed = []
    for o in range(dyn[2], dyn[2] + dyn[3], 16):
        tag, val = struct.unpack_from("<qQ", data, o)
        if tag == 0:
            break
        if tag == 1:
            needed.append(val)
    assert stroff in needed, "old name is not a NEEDED entry"
    data[pos:pos + len(OLD)] = NEW + b"\0" * (len(OLD) - len(NEW))
    open(dst, "wb").write(data)
    print("patched NEEDED at .dynstr+%d: %s -> %s" % (stroff, OLD.decode(), NEW.decode()))
    print("in  sha256", hashlib.sha256(open(src, "rb").read()).hexdigest())
    print("out sha256", hashlib.sha256(data).hexdigest())

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

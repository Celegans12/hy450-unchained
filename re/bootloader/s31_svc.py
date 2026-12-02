#!/usr/bin/env python3
# Find Allwinner ARM_SVC function IDs (0x8000ff00..0x8000ff3f) as literals in U-Boot (Thumb, literal pools)
# and as MOVZ/MOVK or literals in BL31 (AArch64). RUNNSOS is the "run non-secure OS" (AArch64 kernel) call.
import struct, sys, collections
W = '<project>/re/bootloader/work/items/'
for name, base in (('boot_package_u-boot.bin', 0x4a000000), ('boot_package_monitor.bin', 0x48000000)):
    b = open(W + name, 'rb').read()
    hits = collections.defaultdict(list)
    for i in range(0, len(b) - 3, 2):
        v = struct.unpack_from('<I', b, i)[0]
        if 0x8000ff00 <= v <= 0x8000ff3f or 0xc000ff00 <= v <= 0xc000ff3f or 0x8400ff00 <= v <= 0x8400ff3f:
            hits[v].append(hex(base + i))
    # AArch64: movz wN,#0xffXX ; movk wN,#0x8000,lsl#16  -> look for movk #0x8000 lsl16 preceded by movz imm in ff00..ff3f
    if 'monitor' in name:
        for i in range(0, len(b) - 7, 4):
            a, c = struct.unpack_from('<II', b, i)
            if (a & 0x7f800000) == 0x52800000 and (c & 0x7fe00000) == 0x72a00000:  # MOVZ ; MOVK lsl16
                imm = (a >> 5) & 0xffff; hi = (c >> 5) & 0xffff
                if (a & 0x1f) == (c & 0x1f) and hi in (0x8000, 0xc000, 0x8400) and 0xff00 <= imm <= 0xff3f:
                    hits[(hi << 16) | imm].append(hex(base + i) + '(movz/movk)')
    print('==', name)
    for v in sorted(hits): print('  %#x' % v, ' '.join(hits[v][:6]))

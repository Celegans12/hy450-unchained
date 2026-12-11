#!/usr/bin/env python3
"""Read the Android A/B boot control block (struct bootloader_control, magic "BCAB", at offset 2048 of misc) and
print the slot stock U-Boot boots: "<slot letter> <slot_suffix field> <a: prio/tries/successful> <b: ...>".
  misc_ab_slot.py <misc image, or a disk/image plus --offset <byte offset of misc>>
Active slot = highest priority among slots that are bootable (successful or tries left), as U-Boot's
android_ab_select picks it (custom-firmware.md, 2026-12-01). Read-only. 2026-12-11 (build 2e installer).
"""
import struct
import sys
import zlib


def main():
    args = sys.argv[1:]
    off = 0
    if '--offset' in args:
        i = args.index('--offset')
        off = int(args[i + 1], 0)
        del args[i:i + 2]
    if len(args) != 1:
        sys.exit(__doc__)
    with open(args[0], 'rb') as f:
        f.seek(off + 2048)
        b = f.read(32)
    suffix = b[0:4].split(b'\0')[0].decode('ascii', 'replace')
    magic, = struct.unpack_from('<I', b, 4)
    if magic != 0x42414342:
        sys.exit('no bootloader_control (magic %#x)' % magic)
    crc, = struct.unpack_from('<I', b, 28)
    if zlib.crc32(b[:28]) & 0xffffffff != crc:
        sys.exit('bootloader_control CRC mismatch')
    nb_slot = b[9] & 7
    slots = []
    for i in range(max(2, min(nb_slot, 4))):
        s = b[12 + 2 * i]
        prio, tries, ok = s & 15, (s >> 4) & 7, (s >> 7) & 1
        slots.append((prio, tries, ok))
    best = None
    for i, (prio, tries, ok) in enumerate(slots):
        if prio > 0 and (ok or tries > 0) and (best is None or prio > slots[best][0]):
            best = i
    if best is None:
        sys.exit('no bootable slot')
    desc = ' '.join('%s:%d/%d/%d' % ('ab'[i], *slots[i]) for i in range(len(slots)))
    print('%s %s %s' % ('ab'[best], suffix or '-', desc))


if __name__ == '__main__':
    main()

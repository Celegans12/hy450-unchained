#!/usr/bin/env python3
"""Print a GPT partition's unique GUID (lowercase, as the Linux kernel puts it in the PARTUUID uevent) and its
first/last LBA, read from raw GPT sectors (a file holding LBA 0.., e.g. ~/build/h713/emmc-plan/gpt-primary-planned.bin,
or a whole disk image / block device).
  gpt_part_uuid.py <gpt file> <partition name>      -> "<uuid> <first_lba> <last_lba> <index>"
  gpt_part_uuid.py <gpt file> --list                -> one line per used entry
Read-only. 2026-12-11 (build 2e: androidboot.boot_part_uuid for the eMMC chain image).
"""
import struct
import sys
import uuid
import zlib


def entries(path):
    with open(path, 'rb') as f:
        f.seek(512)
        hdr = f.read(92)
        if hdr[:8] != b'EFI PART':
            sys.exit('no GPT header at LBA 1')
        hsize = struct.unpack_from('<I', hdr, 12)[0]
        crc = struct.unpack_from('<I', hdr, 16)[0]
        h = bytearray(hdr[:hsize])
        h[16:20] = b'\0\0\0\0'
        if zlib.crc32(bytes(h)) & 0xffffffff != crc:
            sys.exit('GPT header CRC mismatch')
        lba, n, esize, ecrc = struct.unpack_from('<QIII', hdr, 72)
        f.seek(lba * 512)
        tbl = f.read(n * esize)
        if zlib.crc32(tbl) & 0xffffffff != ecrc:
            sys.exit('GPT entry array CRC mismatch')
    for i in range(n):
        e = tbl[i * esize:(i + 1) * esize]
        if e[:16] == b'\0' * 16:
            continue
        guid = str(uuid.UUID(bytes_le=e[16:32]))
        first, last = struct.unpack_from('<QQ', e, 32)
        name = e[56:128].decode('utf-16-le').rstrip('\0')
        yield i + 1, name, guid, first, last


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    path, want = sys.argv[1], sys.argv[2]
    found = False
    for idx, name, guid, first, last in entries(path):
        if want == '--list':
            print(idx, name, guid, first, last)
            found = True
        elif name == want:
            print(guid, first, last, idx)
            found = True
            break
    if not found:
        sys.exit('partition %s not found' % want)


if __name__ == '__main__':
    main()

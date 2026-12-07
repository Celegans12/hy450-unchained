#!/usr/bin/env python3
"""Set FirstUsableLBA in both GPT headers of a disk image and fix the header CRCs (2026-12-07).

sgdisk --resize-table recomputes FirstUsableLBA from the table end (sector 16 for a 56-entry table). On the HY450
everything below LBA 73728 (boot0 copies, sunxi-package copies, secure storage) must stay outside the usable
range, as in stock's GPT, so no partitioning tool ever allocates there.
Usage: gpt_first_usable.py IMAGE FIRST_USABLE_LBA
"""
import struct
import sys
import zlib

path, first = sys.argv[1], int(sys.argv[2])
with open(path, "r+b") as f:
    def fix(lba):
        f.seek(lba * 512)
        hdr = bytearray(f.read(512))
        assert hdr[:8] == b"EFI PART", f"no GPT header at LBA {lba}"
        size = struct.unpack_from("<I", hdr, 12)[0]
        cur_lba, alt_lba, old_first, last = struct.unpack_from("<QQQQ", hdr, 24)
        # partitions must all start at or after the new first usable LBA
        struct.pack_into("<Q", hdr, 40, first)
        struct.pack_into("<I", hdr, 16, 0)
        struct.pack_into("<I", hdr, 16, zlib.crc32(bytes(hdr[:size])) & 0xFFFFFFFF)
        f.seek(lba * 512)
        f.write(hdr)
        print(f"LBA {lba}: first usable {old_first} -> {first}, last usable {last}, alternate {alt_lba}")
        return alt_lba
    alt = fix(1)
    fix(alt)

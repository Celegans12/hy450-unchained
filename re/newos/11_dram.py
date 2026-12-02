#!/usr/bin/env python3
# HY450 DRAM parameter block from both boot0 copies of our eMMC backup (read-only), using the mainline
# project's own field list (installer/h713/fex.py DRAM_FIELDS) and its vendor-boot0 test.
import sys, os, struct
R = os.path.expanduser('~/fwdl/repos/allwinner-h713-linux/installer')
sys.path.insert(0, R)
from h713 import fex, facts
IMG = '<project>/backup/emmc-head-2713MiB.img'
with open(IMG, 'rb') as f:
    for lba in (16, 256):
        f.seek(lba * 512)
        head = f.read(4096)
        ok = facts.is_vendor_boot0(head)
        d = fex.dram_block(head)
        print(f'== boot0 at LBA {lba}: magic {head[4:12]!r} vendor_boot0={ok}')
        for k in fex.DRAM_FIELDS:
            print(f'  {k:10s} 0x{d[k]:08x}  ({d[k]})')

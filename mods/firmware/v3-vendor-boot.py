#!/usr/bin/env python3
"""v3: vendor_boot with an edited kernel command line (header v3, 2048-byte cmdline field).

- KEEPS androidboot.selinux=permissive: measured 2026-12-02 the device really runs permissive
  (getenforce), and system_server, tvserver, the composer, the audio HAL and init log denials
  (device-audit/selinux-check.txt). Enforcing would break them. An enforcing build needs a
  policy fix first.
- adds init_on_free=1 (zero freed pages: stops stale-data leaks through the Mali / Cedar /
  physical-memory bugs; small CPU cost on free)

Everything else in the image is kept byte-for-byte; the script proves it.
usage: v3-vendor-boot.py <in vendor_boot.fex> <out vendor_boot_v3.img>
"""
import sys, struct

src, dst = sys.argv[1], sys.argv[2]
d = bytearray(open(src, 'rb').read())
assert d[:8] == b'VNDRBOOT', 'not a vendor_boot image'
ver, = struct.unpack('<I', d[8:12])
assert ver == 3, 'expected vendor_boot header v3, got %d' % ver
CMD_OFF, CMD_LEN = 28, 2048
old = bytes(d[CMD_OFF:CMD_OFF + CMD_LEN]).split(b'\0')[0].decode()
args = old.split()
EXPECT = ('loop.max_part=4 androidboot.dynamic_partitions=true androidboot.dynamic_partitions_retrofit=true '
          'androidboot.selinux=permissive androidboot.dtbo_idx=0,1,2 firmware_class.path=/vendor/etc/firmware '
          'buildvariant=user')
assert old == EXPECT, 'cmdline is not the July one:\n%s' % old
args = args + ['init_on_free=1']
new = ' '.join(args).encode()
assert len(new) < CMD_LEN
d[CMD_OFF:CMD_OFF + CMD_LEN] = new + b'\0' * (CMD_LEN - len(new))
open(dst, 'wb').write(d)

o = open(src, 'rb').read()
diff = [i for i in range(len(o)) if o[i] != d[i]]
assert len(o) == len(d) and all(CMD_OFF <= i < CMD_OFF + CMD_LEN for i in diff)
print('old:', old)
print('new:', new.decode())
print('changed bytes: %d, all inside the cmdline field' % len(diff))

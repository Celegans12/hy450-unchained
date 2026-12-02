X=<project>/vendor-fw/hy450-androidpctv/extracted; O=~/ota-work/fanmod; mkdir -p $O/vb
echo "== vendor partition: any fan modules?"; debugfs -R "ls -p /lib/modules" ~/ota-work/apctv/lp/vendor_a.img 2>/dev/null | awk -F/ '{print $6}' | grep -iE 'fan|pwm|gpadc|lradc'
echo "== vendor_boot ramdisk"
python3 - $X/vendor_boot.fex $O/vb <<'PY'
import struct, sys, subprocess
b = open(sys.argv[1], 'rb').read(); out = sys.argv[2]
assert b[:8] == b'VNDRBOOT'
ver, page, kaddr, raddr, rsz = struct.unpack_from('<IIIII', b, 8)
hsz = struct.unpack_from('<I', b, 8 + 20 + 2048)[0] if False else None
# v3 header: magic8 ver4 page4 kaddr4 raddr4 ramdisk_size4 cmdline2048 tags_addr4 name16 header_size4 dtb_size4 dtb_addr8
off = 8 + 4 * 5 + 2048 + 4 + 16
header_size, dtb_size = struct.unpack_from('<II', b, off)
print('vendor_boot v%d page %d ramdisk %d dtb %d' % (ver, page, rsz, dtb_size))
r0 = -(-header_size // page) * page
rd = b[r0:r0 + rsz]
open(out + '/ramdisk.lz4', 'wb').write(rd)
d0 = r0 + -(-rsz // page) * page
open(out + '/vb.dtb', 'wb').write(b[d0:d0 + dtb_size])
PY
cd $O/vb && (lz4 -dc ramdisk.lz4 > ramdisk.cpio 2>/dev/null || gzip -dc ramdisk.lz4 > ramdisk.cpio)
cpio -it < ramdisk.cpio 2>/dev/null | grep -iE 'fan|\.ko$' | head -40
mkdir -p x && cd x && cpio -idm --quiet < ../ramdisk.cpio 2>/dev/null; find . -iname '*fan*'
for m in $(find . -iname '*fan*.ko'); do
  echo "===== $m: $(modinfo -F description $m) parm: $(modinfo -F parm $m | tr '\n' ';')"
  strings -n 4 $m | grep -iE 'speed|duty|level|policy|temp|rpm|fg_|ntc|hwmon|pwm1|cooling|show|store' | grep -vE '^\.|__' | sort -u | head -60
done
echo "== kernel built-in? (vmlinux symbols)"
nm ~/ota-work/apctv/vmx/vmlinux 2>/dev/null | grep -iE ' [tT] .*(pwm_fan|sunxi_fan|fan_)' | head -20

W=~/ota-work/apctv; X=<project>/vendor-fw/hy450-androidpctv/extracted
cd $W
python3 - $X/boot.fex <<'PY'
import struct, sys
b = open(sys.argv[1], 'rb').read()
ks, rs, osv, hs = struct.unpack_from('<IIII', b, 8)
ver = struct.unpack_from('<I', b, 40)[0]
cmd = b[44:44 + 1536].split(b'\0')[0]
print('header v%d kernel %d ramdisk %d os_version %#x header_size %d' % (ver, ks, rs, osv, hs))
print('cmdline:', cmd[:200])
print('used size (pages):', 4096 + -(-ks // 4096) * 4096 + -(-rs // 4096) * 4096)
PY
mkdir -p rd && cd rd && rm -rf * .backup 2>/dev/null; cpio -idm < $W/ramdisk.cpio 2>/dev/null
echo "== .backup/.rmlist"; tr '\0' '\n' < .backup/.rmlist
echo "== .backup/.magisk config"; tr '\0' '\n' < .backup/.magisk | head
echo "== init: current vs backup"; ls -l init .backup/init; file init .backup/init | sed 's#.*/rd/##'
echo "== kernel identical to the 0523 kernel? (no: different build) ; compare kernel to vmlinux build id"
strings -n 20 $W/kernel/kernel.zImage | grep -m1 'Linux version'

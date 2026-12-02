#!/bin/bash
# SELinux / cmdline / env / init_boot comparison; Magisk check on AndroidPCtv init_boot.
W=~/fwdl/hy350max_20260113/work
echo "== env.fex (official) selinux/boot args"; strings -n 4 $W/vA/env.fex | grep -iE 'selinux|bootargs|setargs|androidboot|init=|console|verity|loglevel' | head -30
echo "== vendor_boot header cmdline"; strings -n 8 $W/vA/vendor_boot.fex | grep -m5 -iE 'selinux|androidboot|console='
echo "== boot header cmdline"; strings -n 8 $W/vA/boot.fex | grep -m5 -iE 'selinux=|androidboot\.' 
echo "== init_boot (official) magic"; xxd -l 16 $W/vA/init_boot.fex
for v in vA vB; do
  mkdir -p $W/ib_$v; cd $W/ib_$v
  python3 -I - $W/$v/init_boot.fex <<'PY'
import struct,sys
d=open(sys.argv[1],'rb').read()
assert d[:8]==b'ANDROID!'
ver=struct.unpack_from('<I',d,40)[0]
ks,rs=struct.unpack_from('<II',d,8)
ps=4096
off=ps+((ks+ps-1)//ps)*ps
open('ramdisk.bin','wb').write(d[off:off+rs])
print('hdr v',ver,'kernel',ks,'ramdisk',rs, 'cmdline', d[64:64+1536].split(b'\0')[0][:200])
PY
  f=$(file -b ramdisk.bin); echo "$v ramdisk: $f"
  rm -rf rd; mkdir rd; cd rd
  (lz4 -dc ../ramdisk.bin 2>/dev/null || gzip -dc ../ramdisk.bin 2>/dev/null || xz -dc ../ramdisk.bin) | cpio -idm --quiet 2>/dev/null
  echo "$v ramdisk files:"; find . -maxdepth 2 | sort | head -40
  cd ..
done
echo "== diff ramdisk lists"; diff <(cd $W/ib_vA/rd; find . | sort) <(cd $W/ib_vB/rd; find . | sort)
echo "== magisk strings in apctv boot/init_boot"; for f in $W/vB/boot.fex $W/vB/init_boot.fex $W/vA/boot.fex; do echo "$f: $(grep -ac -i magisk $f)"; done
echo "== boot.fex kernel diff A vs B (first diff offset)"; cmp $W/vA/boot.fex $W/vB/boot.fex | head -2; cmp -l $W/vA/boot.fex $W/vB/boot.fex | wc -l
echo "== init selinux strings"; strings -n 6 $W/ib_vA/rd/init 2>/dev/null | grep -iE 'permissive|selinux=|hotack|enforc' | head -20

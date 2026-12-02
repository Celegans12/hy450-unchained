#!/bin/bash
# Kernel version/arch + vendor_boot ramdisk unpack + module vermagic for H713-May25, H726-Jan26, H726-Apr26.
ls ~/ota-work/tree/july 2>/dev/null; ls ~/ota-work/tree 2>/dev/null | head
for d in hy300pro_h713_apctv hy350max_20260113 hy450max_mf; do
  I=~/fwdl/$d/drv/img; echo "######## $d"
  python3 -I - $I/boot.fex $I/vendor_boot.fex $I <<'PY'
import struct,sys,os,gzip,lzma,zlib
b=open(sys.argv[1],'rb').read()
ks,ko,rs=struct.unpack_from('<III',b,8)
ver=struct.unpack_from('<I',b,40)[0]
print('boot.fex hdr v',ver)
if ver>=3:
    ks,rs=struct.unpack_from('<II',b,8); ps=4096; koff=ps
else:
    ps=struct.unpack_from('<I',b,36)[0]; koff=ps
k=b[koff:koff+ks]; open(sys.argv[3]+'/kernel','wb').write(k)
print('kernel size',ks,'head',k[:4].hex(), 'arm64 magic' if k[0x38:0x3c]==b'ARMd' else '')
v=open(sys.argv[2],'rb').read()
print('vendor_boot magic',v[:8], 'ver',struct.unpack_from('<I',v,8)[0])
vv=struct.unpack_from('<I',v,8)[0]; ps=struct.unpack_from('<I',v,12)[0]
rs=struct.unpack_from('<I',v,24)[0]
hs=struct.unpack_from('<I',v,2096)[0]; ds=struct.unpack_from('<I',v,2100)[0]
print('page',ps,'ramdisk',rs,'hdr',hs,'dtb',ds)
o=((hs+ps-1)//ps)*ps
open(sys.argv[3]+'/vb_ramdisk.bin','wb').write(v[o:o+rs])
o2=o+((rs+ps-1)//ps)*ps
open(sys.argv[3]+'/vb_dtb.bin','wb').write(v[o2:o2+ds])
PY
  cd $I; file -b kernel | head -1
  # find version string in kernel (may be compressed)
  for z in kernel; do
    s=$(strings -n 10 $z | grep -m1 'Linux version'); 
    if [ -z "$s" ]; then
      for m in 1f8b08 fd377a585a 02214c18 89lzo; do off=$(grep -obUaP "$(echo $m | sed 's/../\x&/g')" $z 2>/dev/null | head -1 | cut -d: -f1); [ -n "$off" ] && { echo "comp magic $m at $off"; tail -c +$((off+1)) $z | (gzip -dc 2>/dev/null || xz -dc 2>/dev/null || lz4 -dc 2>/dev/null) > kernel.dec; s=$(strings -n 10 kernel.dec | grep -m1 'Linux version'); [ -n "$s" ] && break; }; done
    fi
    echo "KVER: $s"
  done
  rm -rf vbrd; mkdir vbrd; cd vbrd; (lz4 -dc ../vb_ramdisk.bin 2>/dev/null || gzip -dc ../vb_ramdisk.bin) | cpio -idm --quiet 2>/dev/null
  echo "vendor_boot ramdisk modules:"; find . -name '*.ko' | wc -l; find . -name 'modules.load*' -o -name '*.dep' | head
  cd ..
  echo "dtb: $(file -b vb_dtb.bin)"
done

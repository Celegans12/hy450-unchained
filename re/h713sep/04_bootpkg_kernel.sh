#!/bin/bash
# boot_package items (u-boot, monitor/BL31, scp, optee, dtb, ...) per image + kernel version + DTs decompiled.
W=~/fwdl/h713_20250922_gd/work
for d in ex jul; do mkdir -p $W/$d/bp; echo "== boot_package $d"
python3 -I - $W/$d/boot_package.fex $W/$d/bp <<'PY'
import sys,struct,hashlib
b=open(sys.argv[1],'rb').read(); n=struct.unpack_from('<I',b,0x20)[0]
for i in range(n):
    e=b[0x40+i*0x170:0x40+(i+1)*0x170]
    name=e[:64].split(b'\0')[0].decode(); o,l=struct.unpack_from('<II',e,64)
    open(f'{sys.argv[2]}/{name}','wb').write(b[o:o+l])
    print('  %-10s len %#8x sha %s'%(name,l,hashlib.sha256(b[o:o+l]).hexdigest()[:12]))
PY
for it in monitor scp optee; do [ -f $W/$d/bp/$it ] && echo " -- $it: $(strings -n 6 $W/$d/bp/$it | grep -E 'v[0-9]+\.[0-9]+|Built|20[12][0-9]|version|-g[0-9a-f]{6}' | grep -v '%s %s' | sort -u | head -6 | tr '\n' '|')"; done
done
for it in u-boot monitor scp optee dtb soc-cfg; do a=$(sha256sum $W/ex/bp/$it 2>/dev/null|cut -c1-12); b=$(sha256sum $W/jul/bp/$it 2>/dev/null|cut -c1-12); echo "item $it sep=$a jul=$b $([ "$a" = "$b" ] && echo SAME || echo DIFF)"; done
echo "== kernels"
for d in ex jul; do echo "-- $d"
python3 -I - $W/$d/boot.fex $W/$d <<'PY'
import struct,sys
b=open(sys.argv[1],'rb').read(); ver=struct.unpack_from('<I',b,40)[0]
if ver>=3: ks,rs=struct.unpack_from('<II',b,8); ps=4096
else: ks=struct.unpack_from('<I',b,8)[0]; ps=struct.unpack_from('<I',b,36)[0]
open(sys.argv[2]+'/kernel','wb').write(b[ps:ps+ks]); print('boot hdr v',ver,'kernel',ks, 'cmdline', b[0x40:0x240].split(b'\0')[0] if ver<3 else b[44:44+1536].split(b'\0')[0])
v=open(sys.argv[2].replace('/kernel','')+'/vendor_boot.fex','rb').read()
ps=struct.unpack_from('<I',v,12)[0]; rs=struct.unpack_from('<I',v,24)[0]
print('vendor_boot cmdline', v[28:28+2048].split(b'\0')[0])
hs=struct.unpack_from('<I',v,2096)[0]; ds=struct.unpack_from('<I',v,2100)[0]
o=((hs+ps-1)//ps)*ps; open(sys.argv[2]+'/vb_ramdisk.bin','wb').write(v[o:o+rs])
o2=o+((rs+ps-1)//ps)*ps; open(sys.argv[2]+'/vb_dtb.bin','wb').write(v[o2:o2+ds])
PY
cd $W/$d; s=$(strings -n 10 kernel | grep -m1 'Linux version')
if [ -z "$s" ]; then off=$(grep -obUaP '\x1f\x8b\x08' kernel | head -1 | cut -d: -f1); tail -c +$((off+1)) kernel | gzip -dc > kernel.dec 2>/dev/null; s=$(strings -n 10 kernel.dec | grep -m1 'Linux version'); fi
echo "KVER: $s"
rm -rf vbrd; mkdir vbrd; cd vbrd; (lz4 -dc ../vb_ramdisk.bin 2>/dev/null || gzip -dc ../vb_ramdisk.bin) | cpio -idm --quiet 2>/dev/null; echo "vb modules: $(find . -name '*.ko' | wc -l)"; cd ..
dtc -I dtb -O dts -q -o sunxi.dts sunxi.fex 2>/dev/null; dtc -I dtb -O dts -q -o bp_dtb.dts bp/dtb 2>/dev/null; dtc -I dtb -O dts -q -o vb_dtb.dts vb_dtb.bin 2>/dev/null
ls -la sunxi.dts bp_dtb.dts vb_dtb.dts kernel* 2>&1 | awk '{print $5,$9}'
done
echo "== kernel.dec IKCONFIG present?"; for d in ex jul; do grep -c IKCFG_ST $W/$d/kernel.dec $W/$d/kernel 2>/dev/null; done
echo "== vmlinux.fex"; file $W/ex/vmlinux.fex

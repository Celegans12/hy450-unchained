#!/bin/bash
# Boot chain + raw partitions: Sep vs July factory image. Hashes, version strings, sunxi package items.
W=~/fwdl/h713_20250922_gd/work; S=$W/ex; J=$W/jul
A=<project>/device-audit
python3 -I $A/awimg_list.py "<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img" $J Reserve0.fex mediadata.fex misc.fex vbmeta.fex sunxi_version.fex >/dev/null
echo "== hash compare (sep | jul)"
for f in boot0_nand.fex boot0_sdcard.fex u-boot.fex boot_package.fex sunxi.fex env.fex board.fex config.fex sys_config.fex sys_partition.fex dtbo.fex boot.fex vendor_boot.fex boot-resource.fex Reserve0.fex mediadata.fex misc.fex vbmeta.fex sunxi_version.fex toc0.fex; do
  a=$(sha256sum $S/$f 2>/dev/null | cut -c1-12); b=$(sha256sum $J/$f 2>/dev/null | cut -c1-12); printf '%-20s %s %s %s\n' $f "$a" "$b" "$([ "$a" = "$b" ] && echo SAME || echo DIFF)"; done
echo "== current-bootloader (on-device dump) vs jul"
sha256sum ~/ota-work/current-bootloader/* $J/boot0_sdcard.fex $J/u-boot.fex | cut -c1-12,65-
echo "== boot0 strings"; for d in $S $J; do echo "-- $d"; strings -n 6 $d/boot0_sdcard.fex | grep -iE 'v[0-9]\.[0-9]|20[12][0-9]|dram|version|commit|-g[0-9a-f]{6}' | head -12; done
echo "== boot0 dram para diff (first 0x400 hex lines)"; cmp -l $S/boot0_sdcard.fex $J/boot0_sdcard.fex | wc -l; cmp -l $S/boot0_sdcard.fex $J/boot0_sdcard.fex | head -40
python3 -I - $S/boot0_sdcard.fex $J/boot0_sdcard.fex <<'PY'
import sys,struct
for p in sys.argv[1:]:
    b=open(p,'rb').read()
    # boot0 header: jump, magic eGON.BT0, checksum, length; then private head with dram params at ~0x38
    print(p.split('/')[-2], b[4:12], 'len',struct.unpack_from('<I',b,16)[0], 'ver', b[0x14:0x18], b[0x18:0x20])
    print('  words 0x30..0xd0:', ' '.join('%08x'%x for x in struct.unpack_from('<40I',b,0x30)))
PY
echo "== u-boot / boot_package strings"
for d in $S $J; do echo "-- $d"
 strings -n 5 $d/u-boot.fex | grep -E 'U-Boot 20|2018\.0[57]' | sort -u | head -4
 strings -n 5 $d/boot_package.fex | grep -E 'U-Boot 20|^20[12][0-9]\.[0-9.]+(-[0-9]+)?(-g[0-9a-f]+)?(-dirty)?$|BL31|v2\.[0-9]\(|Built : |optee|OP-TEE|gcc version|^[0-9]+\.[0-9]+\.[0-9]+$|scp|arisc' | sort -u | head -20
 python3 -I - $d/boot_package.fex <<'PY'
import sys,struct,hashlib
b=open(sys.argv[1],'rb').read()
print(' magic',b[:16])
n=struct.unpack_from('<I',b,0x2c)[0] if b[:8]==b'sunxi-pa' else 0
# sbrom package: header 0x400? items each 0x170 starting at 0x400? try scan for names
off=0x400
for i in range(12):
    e=b[off+i*0x170:off+(i+1)*0x170]
    name=e[:64].split(b'\0')[0]
    if not name or not name.isascii(): break
    o,l=struct.unpack_from('<II',e,64)
    print('  item %-12s off %#8x len %#8x sha %s'%(name.decode(),o,l,hashlib.sha256(b[o:o+l]).hexdigest()[:12]))
PY
done
echo "== sunxi_version"; xxd $S/sunxi_version.fex; xxd $J/sunxi_version.fex
echo "== env diff"; diff <(strings -n 3 $J/env.fex) <(strings -n 3 $S/env.fex)
echo "== sys_config diff"; diff <(tr -d '\r' < $J/sys_config.fex) <(tr -d '\r' < $S/sys_config.fex)
echo "== sys_partition diff"; diff <(tr -d '\r' < $J/sys_partition.fex) <(tr -d '\r' < $S/sys_partition.fex)
echo "== board.fex"; cmp -l $J/board.fex $S/board.fex | head; strings $S/board.fex | head

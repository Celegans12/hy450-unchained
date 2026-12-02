#!/bin/bash
# DT diff (U-Boot/kernel sunxi.fex DTB) + dtbo entries, Sep vs July image; also vs our on-device ~/ota-work/dt/sunxi.dts.
W=~/fwdl/h713_20250922_gd/work; O=<project>/re/h713sep/out
norm(){ sed -E 's/phandle = <0x[0-9a-f]+>/phandle = <P>/; s/<0x[0-9a-f]+>;$/&/' "$1"; }
diff -u $W/jul/sunxi.dts $W/ex/sunxi.dts > $O/05_sunxi_dts.diff; echo "sunxi.dts diff lines: $(wc -l < $O/05_sunxi_dts.diff)"
echo "== on-device dt vs jul image dt: $(diff ~/ota-work/dt/sunxi.dts $W/jul/sunxi.dts | wc -l) lines"
echo "== model/compatible"; grep -m3 -E '^\s(model|compatible)' $W/ex/sunxi.dts $W/jul/sunxi.dts
echo "== ir_boot_recovery / box_start_os"; grep -n -B2 -A8 -iE 'ir_boot_recovery|box_start_os' $W/ex/sunxi.dts | head -60; echo ---; grep -n -A8 -iE 'ir_boot_recovery|box_start_os' $W/jul/sunxi.dts | head -40
echo "== dtbo"
for d in ex jul; do mkdir -p $W/$d/dtbo
python3 -I - $W/$d/dtbo.fex $W/$d/dtbo <<'PY'
import struct,sys,hashlib
b=open(sys.argv[1],'rb').read(); assert b[:4]==bytes.fromhex('d7b7ab1e')
n=struct.unpack_from('>I',b,16)[0]; eo=struct.unpack_from('>I',b,20)[0]
for i in range(n):
    sz,off,id_,rev=struct.unpack_from('>IIII',b,eo+i*32)
    open(f'{sys.argv[2]}/dtbo{i}.dtb','wb').write(b[off:off+sz]); print(f'  {i} id {id_:#x} rev {rev:#x} size {sz} sha {hashlib.sha256(b[off:off+sz]).hexdigest()[:12]}')
PY
for f in $W/$d/dtbo/*.dtb; do dtc -I dtb -O dts -q -o ${f%.dtb}.dts $f; done; done
for i in 0 1 2; do echo "-- dtbo$i diff"; diff $W/jul/dtbo/dtbo$i.dts $W/ex/dtbo/dtbo$i.dts | head -60; done

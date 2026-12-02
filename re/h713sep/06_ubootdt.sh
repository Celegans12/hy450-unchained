#!/bin/bash
# U-Boot embedded DTBs (FDT blobs inside u-boot.fex): extract, decompile, diff; ir_boot_recovery + keys.
W=~/fwdl/h713_20250922_gd/work; O=<project>/re/h713sep/out
for d in ex jul; do mkdir -p $W/$d/ubdt
python3 -I - $W/$d/u-boot.fex $W/$d/ubdt <<'PY'
import sys,struct
b=open(sys.argv[1],'rb').read(); i=0;n=0
while True:
    i=b.find(b'\xd0\x0d\xfe\xed',i)
    if i<0: break
    sz=struct.unpack_from('>I',b,i+4)[0]
    if 0x100<sz<0x100000 and struct.unpack_from('>I',b,i+20)[0] in (16,17):
        open(f'{sys.argv[2]}/ub{n}.dtb','wb').write(b[i:i+sz]); print(' fdt',n,'at',hex(i),'size',sz); n+=1; i+=sz
    else: i+=4
PY
for f in $W/$d/ubdt/*.dtb; do dtc -I dtb -O dts -q -o ${f%.dtb}.dts $f; done; done
echo "== on-device pkg_dtb0 vs jul ub0: $(diff ~/ota-work/dt/pkg_dtb0.dts $W/jul/ubdt/ub0.dts | wc -l) lines"
diff -u $W/jul/ubdt/ub0.dts $W/ex/ubdt/ub0.dts > $O/06_uboot_dt.diff; wc -l < $O/06_uboot_dt.diff
echo "== ir_boot_recovery sep"; grep -n -A14 'ir_boot_recovery {' $W/ex/ubdt/ub0.dts
echo "== ir_boot_recovery jul"; grep -n -A14 'ir_boot_recovery {' $W/jul/ubdt/ub0.dts
echo "== box_start_os / eraseflag"; grep -n -A5 -E 'box_start_os|eraseflag' $W/ex/ubdt/ub0.dts | head -20

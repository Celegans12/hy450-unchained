#!/bin/bash
# Build a module dir (arg1) against the kit and compare it with a stock module.
. <project>/mods/kernel/env.sh
M=${1:-<project>/mods/kernel/hello}
W=$KB/build/$(basename $M); rm -rf $W; mkdir -p $W; cp -a $M/. $W/
# M= builds skip arch stack_protector_prepare, so pass the per-task SSP args (stock: THREAD_SZ_ORDER 1, TI_STACK_CANARY 24)
SSP="-fplugin-arg-arm_ssp_per_task_plugin-tso=$(awk '$2=="THREAD_SZ_ORDER"{print $3}' $KDIR/include/generated/asm-offsets.h) -fplugin-arg-arm_ssp_per_task_plugin-offset=$(awk '$2=="TI_STACK_CANARY"{print $3}' $KDIR/include/generated/asm-offsets.h)"
echo "SSP: $SSP"
make -C $KDIR M=$W KCFLAGS="$SSP" HOSTCFLAGS="$HOSTCFLAGS" HOSTCXXFLAGS="$HOSTCXXFLAGS" modules 2>&1 | tail -15
KO=$(ls $W/*.ko | head -1); [ -f "$KO" ] || exit 1
STOCK=~/ota-work/tree/july/vendor/lib/modules/mali_kbase.ko
echo "== ours: $KO"; echo "== stock: $STOCK"
for k in $KO $STOCK; do
  ${CROSS_COMPILE}readelf -p .modinfo $k | grep -E 'vermagic'
  ${CROSS_COMPILE}readelf -SW $k | awk '/this_module/ {print "this_module size", $6}'
done
# every imported CRC must equal the stock vmlinux CRC
python3 - $KO $KB/stock/crcs.txt <<'PY'
import sys,struct,subprocess
ko,crcf=sys.argv[1],sys.argv[2]
crc={l.split()[1]:int(l.split()[0],16) for l in open(crcf)}
data=open(ko,'rb').read()
out=subprocess.run(['readelf','-SW',ko],capture_output=True,text=True).stdout
for l in out.splitlines():
    if '__versions' in l:
        f=l.split(']')[1].split(); off=int(f[3],16); size=int(f[4],16)
blob=data[off:off+size]; bad=0; n=0
for i in range(0,len(blob),64):
    c,=struct.unpack('<I',blob[i:i+4]); name=blob[i+4:i+64].split(b'\0')[0].decode()
    n+=1
    if crc.get(name)!=c: bad+=1; print('MISMATCH',name,hex(c),hex(crc.get(name,0)))
print('versions',n,'mismatch',bad)
PY
${CROSS_COMPILE}nm $KO | grep -i stack_chk || echo "no __stack_chk refs"

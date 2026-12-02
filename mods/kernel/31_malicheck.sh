. <project>/mods/kernel/env.sh
KO=${1:-$KB/build/mali-r38p2/kernel/drivers/gpu/arm/midgard/mali_kbase.ko}
grep -iE "warning" $KB/mali-${VER:-r38p2}.log | grep -v "^ *$" | sed 's/.*warning: //' | sort | uniq -c | sort -rn | head -15
${CROSS_COMPILE}readelf -p .modinfo $KO | grep -E "vermagic|depends"
${CROSS_COMPILE}nm -u $KO | awk '{print $2}' | sort > /tmp/und.txt
awk '{print $2}' $KB/stock/crcs.txt | sort > /tmp/exp.txt
echo "undefined: $(wc -l < /tmp/und.txt), missing from stock kernel:"; comm -23 /tmp/und.txt /tmp/exp.txt
python3 - $KO $KB/stock/crcs.txt <<'PY'
import sys,struct,subprocess
ko,crcf=sys.argv[1],sys.argv[2]
crc={l.split()[1]:int(l.split()[0],16) for l in open(crcf)}
data=open(ko,'rb').read()
for l in subprocess.run(['readelf','-SW',ko],capture_output=True,text=True).stdout.splitlines():
    if '__versions' in l:
        f=l.split(']')[1].split(); off=int(f[3],16); size=int(f[4],16)
blob=data[off:off+size]; bad=0; n=0
for i in range(0,len(blob),64):
    c,=struct.unpack('<I',blob[i:i+4]); name=blob[i+4:i+64].split(b'\0')[0].decode(); n+=1
    if crc.get(name)!=c: bad+=1; print('MISMATCH',name)
print('versions',n,'mismatch',bad)
PY
# stripped deployable copy
${CROSS_COMPILE}strip --strip-debug -o <project>/mods/kernel/out/mali_kbase_r38.ko $KO
ls -la <project>/mods/kernel/out/mali_kbase_r38.ko ~/ota-work/tree/july/vendor/lib/modules/mali_kbase.ko
sha256sum <project>/mods/kernel/out/mali_kbase_r38.ko

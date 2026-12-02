cd ~/ota-work/tree
O=<project>/re/febjuly/out
file ~/ota-work/kernel-old/Image ~/ota-work/kernel-old/kernel.zImage | cut -c1-150
python3 - <<'PY'
import zlib,re
for f in ['~/ota-work/kernel-old/kernel.zImage','~/ota-work/kernel-old/Image']:
    d=open(f,'rb').read()
    m=re.search(rb'Linux version 5[^\n\x00]*',d)
    if m: print(f,m.group()); continue
    i=d.find(b'\x1f\x8b\x08')
    while i>=0:
        try:
            x=zlib.decompressobj(31).decompress(d[i:])
            m=re.search(rb'Linux version 5[^\n\x00]*',x)
            if m: print(f,'gz',m.group()); break
        except Exception: pass
        i=d.find(b'\x1f\x8b\x08',i+1)
PY
{
for m in $(ls old/vendor/lib/modules); do
 a=$(modinfo -F vermagic old/vendor/lib/modules/$m 2>/dev/null); b=$(modinfo -F vermagic july/vendor/lib/modules/$m 2>/dev/null)
 sa=$(modinfo -F srcversion old/vendor/lib/modules/$m 2>/dev/null); sb=$(modinfo -F srcversion july/vendor/lib/modules/$m 2>/dev/null)
 va=$(modinfo -F version old/vendor/lib/modules/$m 2>/dev/null); vb=$(modinfo -F version july/vendor/lib/modules/$m 2>/dev/null)
 [ "$sa" = "$sb" ] && s=srcsame || s=SRCDIFF
 echo "$m $s ver[$va|$vb]"
done
echo; modinfo -F vermagic old/vendor/lib/modules/mali_kbase.ko july/vendor/lib/modules/mali_kbase.ko
} > $O/modules.txt
grep -c srcsame $O/modules.txt; grep SRCDIFF $O/modules.txt; tail -2 $O/modules.txt

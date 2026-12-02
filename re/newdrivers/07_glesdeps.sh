#!/bin/bash
# H726 libGLES_mali + gralloc.hermes: needed libs and undefined symbols vs what our Android 11 provides.
O=<project>/re/newdrivers/gpu
OS=~/ota-work/tree/july/system/system; OV=~/ota-work/tree/july/vendor
ls $OS/lib | head -3 >/dev/null || echo "no our system lib"
NV=~/fwdl/hy450max_mf/work/tree/vendor_a; NS=~/fwdl/hy450max_mf/work/tree/system_a/system
check(){ f=$1; echo "=== $f"; readelf -d $f | awk '/NEEDED/{print $NF}' | tr -d '[]' | while read n; do
   loc=""; for d in $OS/lib $OV/lib $OS/apex/*/lib $OV/lib/hw; do [ -e $d/$n ] && loc="$loc ${d#$HOME/ota-work/tree/july/}"; done; echo "  NEEDED $n -> ours:${loc:- MISSING}"; done
  readelf --dyn-syms -W $f | awk '$7=="UND" && $8!=""{print $8}' | sed 's/@.*//' | sort -u > /tmp/und.txt
  : > /tmp/prov.txt
  for n in $(readelf -d $f | awk '/NEEDED/{print $NF}' | tr -d '[]'); do for d in $OS/lib $OV/lib; do [ -e $d/$n ] && readelf --dyn-syms -W $d/$n | awk '$7!="UND"{print $8}' | sed 's/@.*//' >> /tmp/prov.txt; done; done
  # bionic libc/libm/libdl in runtime apex
  for n in libc.so libm.so libdl.so; do p=$(find $OS/apex ~/ota-work/tree/july/system -path '*runtime*' -name $n 2>/dev/null | head -1); [ -n "$p" ] && readelf --dyn-syms -W $p | awk '$7!="UND"{print $8}' | sed 's/@.*//' >> /tmp/prov.txt; done
  sort -u /tmp/prov.txt > /tmp/prov2.txt
  comm -23 /tmp/und.txt /tmp/prov2.txt | grep -vE '^(__cxa_|_ITM|__gmon|__register_frame|__deregister_frame)' > $O/missing_$(basename $f).txt
  echo "  UND $(wc -l < /tmp/und.txt), unresolved against our libs: $(wc -l < $O/missing_$(basename $f).txt)"; head -25 $O/missing_$(basename $f).txt | sed 's/^/    /'
}
find $OS/apex -maxdepth 3 -name 'libc.so' | head -3
check $NV/lib/egl/libGLES_mali.so
check $NV/lib/hw/gralloc.hermes.so
check $NV/lib/hw/hwcomposer.hermes.so
check $OV/lib/egl/libGLES_mali.so
echo "== where is V4-ndk in A14"; find ~/fwdl/hy450max_mf/work/tree -name 'android.hardware.graphics.common-V*-ndk*.so' | sed "s|$HOME/||"
echo "== gralloc.hermes heap strings"; strings -n 5 $NV/lib/hw/gralloc.hermes.so | grep -E '^/dev|heap|ion' | sort -u | head
echo "== gralloc.ares heap strings"; strings -n 5 $OV/lib/hw/gralloc.ares.so | grep -E '^/dev|heap|ion' | sort -u | head
echo "== our kernel config heaps"; grep -E 'DMABUF_HEAPS|CONFIG_ION' <project>/re/kernel/july.config
echo "== libGLES diffs"; for f in $OV/lib/egl/libGLES_mali.so $NV/lib/egl/libGLES_mali.so; do readelf -n $f | grep -i 'build id'; strings -n 8 $f | grep -iE 'r20p0|git|[0-9]{4}-[0-9]{2}-[0-9]{2}|clang version|Android \(' | sort -u | head -6; done

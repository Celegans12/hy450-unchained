#!/bin/bash
# GPU: kbase module, sunxi glue symbols, DT gpu node, libGLES_mali, gralloc for ours vs 3 images.
OURV=~/ota-work/tree/july/vendor; OURM=~/ota-work/vendorlibs/lib/modules
declare -A V M D
V[ours]=$OURV; M[ours]=$OURM/mali_kbase.ko
V[h713may]=~/fwdl/hy300pro_h713_apctv/drv/tree/vendor_a; M[h713may]=$(find ${V[h713may]} -name mali_kbase.ko)
V[h726jan]=~/fwdl/hy350max_20260113/work/tree/vendor_a; M[h726jan]=$(find ~/fwdl/hy350max_20260113/work/tree/vendor_dlkm_a ~/fwdl/hy350max_20260113/drv/img/vbrd -name mali_kbase.ko|head -1)
V[h726apr]=~/fwdl/hy450max_mf/work/tree/vendor_a; M[h726apr]=$(find ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a ~/fwdl/hy450max_mf/drv/img/vbrd -name mali_kbase.ko|head -1)
O=<project>/re/newdrivers/gpu; mkdir -p $O
for k in ours h713may h726jan h726apr; do
  echo "################ $k"
  m=${M[$k]}; echo "kbase: $m"; sha256sum $m | cut -c1-16; stat -c%s $m
  modinfo $m | grep -vE '^(parm|alias|depends|srcversion|intree|retpoline|name|sig)' 
  strings -n 6 $m | grep -m3 -oE '[A-Za-z0-9_./-]*(longan|mali-bifrost|modules/gpu)[A-Za-z0-9_./-]*'
  nm $m 2>/dev/null | grep -iE ' [tTdDbBrR] .*sunxi' | awk '{print $3}' | sort -u > $O/sunxi_syms_$k.txt; echo "sunxi syms: $(wc -l < $O/sunxi_syms_$k.txt)"
  nm $m | awk '{print $NF}' | sort -u > $O/allsyms_$k.txt
  strings -n 4 $m | grep -iE 'sunxi|dvfs|scenectrl|independent_power|gpu_idle|ipa_dvfs|0x%08x|vf-table|opp' | sort -u > $O/sunxi_strs_$k.txt
  echo "-- vendor GPU libs"; for f in $(find ${V[$k]} \( -name 'libGLES_mali*' -o -name 'gralloc*.so' -o -name '*graphics.allocator*' -o -name '*graphics.mapper*' -o -name 'mapper.*' -o -name '*composer*' -o -name 'hwcomposer*' -o -name 'libvulkan_mali*' -o -name 'vulkan.*.so' \) -type f | sort); do
     echo "$(sha256sum $f|cut -c1-12) $(stat -c%s $f) $(file -b $f | cut -d, -f1-2) ${f#${V[$k]}/}"; done
  g=$(find ${V[$k]} -name 'libGLES_mali.so' | grep -v lib64 | head -1)
  echo "-- libGLES ver: $(strings -n 6 $g | grep -oE 'r[0-9]+p[0-9]+-[0-9]+[a-z]+[0-9]+' | sort -u | tr '\n' ' ')"
  strings -n 6 $g | grep -E 'Mali-G|Mali-T' | sort -u | head -5 | tr '\n' '|' ; echo
  readelf -d $g | grep -E 'NEEDED|SONAME' | awk '{print $NF}' | tr '\n' ' '; echo
  readelf -V $g | grep -oE 'Name: [A-Z_0-9.]+' | sort -u | tr '\n' ' '; echo
  readelf --dyn-syms -W $g | awk '$7=="UND"{print $8}' | sort -u > $O/gles_und_$k.txt; echo "UND syms: $(wc -l < $O/gles_und_$k.txt)"
  echo "-- mali gralloc build strings:"
  for f in $(find ${V[$k]} \( -name 'gralloc*.so' -o -name '*graphics.allocator*' -o -name '*graphics.mapper*' -o -name 'mapper.*' \) -type f | grep -v lib64); do
     echo " $f: $(strings -n 5 $f | grep -iE 'r[0-9]+p[0-9]+|gralloc[_ ]version|GRALLOC_VERSION|bifrost|private_handle|arm\.graphics|libgralloc|_ion|dma_heap|sunxi_drm_heap|dmabuf_heap|AFBC' | sort -u | head -12 | tr '\n' '|')"; done
done
echo "################ DT gpu nodes"
dtc -I dtb -O dts ~/fwdl/hy300pro_h713_apctv/drv/img/vb_dtb.bin 2>/dev/null > $O/dt_h713may.dts
dtc -I dtb -O dts ~/fwdl/hy350max_20260113/drv/img/vb_dtb.bin 2>/dev/null > $O/dt_h726jan.dts
dtc -I dtb -O dts ~/fwdl/hy450max_mf/drv/img/vb_dtb.bin 2>/dev/null > $O/dt_h726apr.dts
for k in h713may h726jan h726apr; do echo "== $k"; grep -m1 -E '^\s*compatible' $O/dt_$k.dts; grep -m1 -E 'model' $O/dt_$k.dts; awk '/gpu@[0-9a-f]+ \{/{p=1} p{print} p&&/^\t\t\};/{exit}' $O/dt_$k.dts | head -40; done

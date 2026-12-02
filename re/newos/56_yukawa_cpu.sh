#!/bin/bash
# Can the prebuilt Mesa run on a Cortex-A53 (ARMv8.0)? Count ARMv8.1+ instructions (LSE atomics, RDMA,
# dotprod, fp16 arith) in each build, and read the Android API level note and the Mali ion dependency.
cd ~/tools/dl/yukawa
N=p-20251218/vendor/amlogic/yukawa/gpu/20251218/mesa
for d in a55 a73; do
  for f in $N/$d/lib64/egl/libgallium_dri.so $N/$d/lib64/hw/vulkan.mesa.so; do
    echo "-- $d $(basename $f)"
    llvm-objdump -d --no-show-raw-insn $f 2>/dev/null | awk '{print $2}' > /tmp/ops.$$ || aarch64-linux-gnu-objdump -d $f | awk '{print $3}' > /tmp/ops.$$
    echo "  insns: $(wc -l < /tmp/ops.$$)  LSE(cas/ldadd/swp/ldset/ldclr/stadd..): $(grep -cE '^(cas|casa|casal|casl|casp|ldadd|ldset|ldclr|ldeor|ldsmax|ldumax|swp|stadd|stset|stclr)' /tmp/ops.$$)  sdot/udot: $(grep -cE '^(sdot|udot)$' /tmp/ops.$$)  sqrdmlah: $(grep -cE '^sqrdml[as]h' /tmp/ops.$$)"
    readelf -n $f | grep -A2 -i android | grep -iE 'api|version|description' | head -3
  done
done
rm -f /tmp/ops.$$
which llvm-objdump aarch64-linux-gnu-objdump
echo "-- Mali blob: ion / mali ioctl strings"
strings -a p-20241217/vendor/amlogic/yukawa/gpu/20241217/gondul_ion/libGLES_mali_default_8a_64-p-r16p0gralloc1.so | grep -E '/dev/(ion|mali|dma_heap)|ion_alloc|gralloc' | sort -u | head

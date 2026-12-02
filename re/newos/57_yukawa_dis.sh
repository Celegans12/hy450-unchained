#!/bin/bash
# Disassemble the Mesa builds with the build container's llvm-objdump and count ARMv8.1+ instructions
# that a Cortex-A53 (ARMv8.0) would trap on.
set -e
S=~/tools/dl/yukawa/p-20251218/vendor/amlogic/yukawa/gpu/20251218/mesa
W=~/build/h713/.yukawa-tmp; rm -rf $W; mkdir -p $W
for d in a55 a73; do cp $S/$d/lib64/egl/libgallium_dri.so $W/$d-gallium.so; cp $S/$d/lib64/hw/vulkan.mesa.so $W/$d-vulkan.so; done
podman start h713-build >/dev/null
M=$(podman inspect h713-build --format '{{range .Mounts}}{{.Source}}={{.Destination}} {{end}}'); echo "mounts: $M"
SRC=$(echo $M | tr ' ' '\n' | grep "^$HOME/build/h713=" | cut -d= -f2)
[ -n "$SRC" ] || { echo "no mount of ~/build/h713"; exit 1; }
OD=$(podman exec h713-build bash -c 'ls /usr/bin/llvm-objdump* /usr/lib/llvm-*/bin/llvm-objdump 2>/dev/null | head -1')
echo "objdump: $OD"
for f in a55-gallium a55-vulkan a73-gallium a73-vulkan; do
  podman exec h713-build bash -c "$OD -d --no-show-raw-insn $SRC/.yukawa-tmp/$f.so | awk -F'\t' 'NF>=2{print \$2}' | awk '{print \$1}' | sort | uniq -c | sort -rn" > $W/$f.ops
  T=$(awk '{s+=$1} END{print s}' $W/$f.ops)
  L=$(grep -E ' (cas|casa|casal|casl|casp|caspal|ldadd|ldadda|ldaddal|ldaddl|ldset|ldsetal|ldclr|ldclral|ldeor|swp|swpal|swpa|swpl|stadd|stset|stclr|ldaddb|ldaddh|casalb|casalh|swpalb|ldapr|ldaprb)[a-z]*$' $W/$f.ops | awk '{s+=$1} END{print s+0}')
  D=$(grep -E ' (sdot|udot|sqrdmlah|sqrdmlsh|fmlal|fmlal2|bfdot|usdot)$' $W/$f.ops | awk '{s+=$1} END{print s+0}')
  echo "$f: total $T  LSE/RCpc $L  dotprod/rdma/fp16fml $D"
  grep -E ' (cas|ldadd|swp|ldset|ldclr|sdot|udot|ldapr)' $W/$f.ops | head -5
done
podman stop h713-build >/dev/null

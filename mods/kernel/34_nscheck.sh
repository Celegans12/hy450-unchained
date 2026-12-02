#!/bin/bash
# Check modules for namespace imports and build problems.
. <project>/mods/kernel/env.sh
grep -iE "error|warning: modpost|namespace" $KB/mali-r38p2.log | head -5
echo "mali log lines: $(wc -l < $KB/mali-r38p2.log)"
for k in $KB/build/hy450fix/hy450fix.ko $KB/build/mali-r38p2/kernel/drivers/gpu/arm/midgard/mali_kbase.ko; do
  echo "== $(basename $k)"
  ${CROSS_COMPILE}readelf -p .modinfo $k | grep -E "import_ns|vermagic"
  echo "namespaced imports:"
  ${CROSS_COMPILE}nm -u $k | awk '{print $2}' | while read s; do
    awk -F'\t' -v s="$s" '$2==s && $5!="" {print "  " s " -> " $5}' $KDIR/Module.symvers
  done
done
sha256sum <project>/mods/kernel/out/*.ko

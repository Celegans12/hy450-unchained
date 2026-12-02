#!/bin/bash
M=~/build/h713/kbase-r47p0/src/kernel/drivers/gpu/arm/midgard
for f in backend/gpu/mali_kbase_jm_rb.c device/backend/mali_kbase_device_hw_jm.c mali_kbase.h mali_kbase_jd.c; do
  echo "=== $f"; grep -nE -B2 -A3 'amlogic|meson|AMLOGIC|MESON|aml_|_aml' $M/$f | cut -c1-140 | head -30
done
echo "=== Kbuild platform selection + Amlogic flags"; grep -nE 'PLATFORM|amlogic|meson|AML' $M/Kbuild | head -20
echo "=== arm devicetree platform Kbuild"; cat $M/platform/devicetree/Kbuild

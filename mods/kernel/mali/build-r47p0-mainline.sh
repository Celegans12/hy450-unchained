#!/bin/bash
# Build Arm Mali kbase r47p0 (Google Nest mirror, UK 11.42) for the HY450 mainline kernel (Linux 6.18, H713 series)
# as an out-of-tree module in the h713-build container. Platform "h713" (overlay-r47p0-mainline).
# Inputs: ~/build/h713/kbase-r47p0/src (from re/newos/95_nest_r47.sh), our kernel build tree.
# Output: ~/build/h713/kbase-r47p0/work/.../mali_kbase.ko, log kbase-r47p0/build.log
set -e
P=<project>/mods/kernel/mali
B=~/build/h713/kbase-r47p0; S=$B/src/kernel; W=$B/work
rm -rf $W; mkdir -p $W; cp -a $S/drivers $S/include $W/
M=$W/drivers/gpu/arm/midgard
cp -a $P/overlay-r47p0-mainline/. $W/
# Arm's generic devicetree platform files: Nest's copies are Amlogic-modified, Rockchip's g29p1 copies are Arm's
# plain ones (re/newos/91_kbase_fetch.sh). Our own mali_kbase_config_platform.h comes from the overlay.
RKP=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost/platform/devicetree
for f in mali_kbase_config_devicetree.c mali_kbase_runtime_pm.c mali_kbase_clk_rate_trace.c; do
  cp $RKP/$f $M/platform/h713/
done
for p in $P/patches-r47p0-mainline/*.patch; do
  [ -f "$p" ] || continue; (cd $W && patch -p1 -s --no-backup-if-mismatch < $p) || { echo "PATCH FAILED $p"; exit 1; }; echo "applied $(basename $p)"
done
K=/work/mainline/build/$(basename $(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1))
podman start h713-build >/dev/null
podman exec -w /work/kbase-r47p0/work/drivers/gpu/arm/midgard h713-build bash -c "
  make KDIR=$K ARCH=arm64 LLVM=1 -j\$(nproc) -k \
    CONFIG_MALI_MIDGARD=m CONFIG_MALI_PLATFORM_NAME=h713 CONFIG_MALI_GATOR_SUPPORT=n \
    CONFIG_MALI_DEVFREQ=y CONFIG_MALI_MIDGARD_DVFS=n CONFIG_MALI_KUTF=n CONFIG_MALI_TRACE_POWER_GPU_WORK_PERIOD=n \
    KCFLAGS='-I/work/kbase-r47p0/work/include' 2>&1" > $B/build.log || true
podman kill h713-build >/dev/null 2>&1 || true
echo "errors: $(grep -c ' error: ' $B/build.log)"
grep -E ' error: |undefined!|ERROR: modpost' $B/build.log | sed -E 's#/work/kbase-r47p0/work/drivers/gpu/arm/midgard/##; s#\./##g' | sort | uniq -c | sort -rn | head -50
ls -la $M/mali_kbase.ko 2>/dev/null || echo "no .ko yet"

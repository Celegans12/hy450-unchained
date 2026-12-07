#!/bin/bash
# Build Arm Mali kbase g29p1-12eac0 (Rockchip kernel develop-6.12, UK 11.46) for the HY450 mainline kernel
# (Linux 6.18, H713 series) as an out-of-tree module in the h713-build container. Platform "h713".
# Inputs: ~/build/h713/kbase-g29p1/rk (sparse clone, re/newos/91_kbase_fetch.sh + 94_kbase_hdrs.sh), our kernel tree.
# Output: ~/build/h713/kbase-g29p1/work/drivers/gpu/arm/bifrost/bifrost_kbase.ko, log kbase-g29p1/build.log
set -e
P=<project>/mods/kernel/mali
B=~/build/h713/kbase-g29p1; S=$B/rk; W=$B/work
rm -rf $W; mkdir -p $W; cp -a $S/drivers $S/include $W/
M=$W/drivers/gpu/arm/bifrost
cp -a $P/overlay-g29p1-mainline/. $W/
for f in mali_kbase_config_devicetree.c mali_kbase_runtime_pm.c mali_kbase_clk_rate_trace.c; do
  cp $M/platform/devicetree/$f $M/platform/h713/
done
for p in $P/patches-g29p1-mainline/*.patch; do
  [ -f "$p" ] || continue; (cd $W && patch -p1 -s --no-backup-if-mismatch < $p) || { echo "PATCH FAILED $p"; exit 1; }; echo "applied $(basename $p)"
done
# Kernel tree: the Android-config build (CONFIG_ANDROID_BINDER_IPC=y; modversions + preempt, so the vermagic differs
# from the Debian tree) unless KFLAVOR=debian. The module must be built against the exact tree it loads into.
KT=""
for d in $(ls -dtr ~/build/h713/mainline/build/linux-6.18.38-*); do   # oldest first: the newest matching tree wins
  a=$(grep -c '^CONFIG_ANDROID_BINDER_IPC=y' $d/.config || true)
  e=$(grep -c '^CONFIG_EXT4_FS_SECURITY=y' $d/.config || true)   # the current Android tree (2026-12-05: ext4 labels)
  if [ "${KFLAVOR:-android}" = android ] && [ "$a" = 1 ] && [ "$e" = 1 ]; then KT=$d; fi
  if [ "${KFLAVOR:-android}" = debian ] && [ "$a" = 0 ]; then KT=$d; fi
done
[ -n "$KT" ] || { echo "no ${KFLAVOR:-android} kernel tree"; exit 1; }
K=/work/mainline/build/$(basename $KT); echo "kernel tree: $K"
podman start h713-build >/dev/null
podman exec -w /work/kbase-g29p1/work/drivers/gpu/arm/bifrost h713-build bash -c "
  make KDIR=$K ARCH=arm64 LLVM=1 -j\$(nproc) -k \
    CONFIG_MALI_BIFROST=m CONFIG_MALI_PLATFORM_NAME=h713 CONFIG_MALI_BIFROST_GATOR_SUPPORT=n \
    CONFIG_MALI_BIFROST_DEVFREQ=y CONFIG_MALI_BIFROST_DVFS=n CONFIG_MALI_KUTF=n CONFIG_MALI_TRACE_POWER_GPU_WORK_PERIOD=n \
    KCFLAGS='-I/work/kbase-g29p1/work/include' 2>&1" > $B/build.log || true
podman kill h713-build >/dev/null 2>&1 || true
echo "errors: $(grep -c ' error: ' $B/build.log)"
grep -E ' error: |undefined!|ERROR: modpost|No rule to make target' $B/build.log | sed -E 's#/work/kbase-g29p1/work/drivers/gpu/arm/bifrost/##; s#\./##g' | sort | uniq -c | sort -rn | head -50
ls -la $M/bifrost_kbase.ko 2>/dev/null || echo "no .ko yet"
# Hand the module to 160 (it stages mods/kernel/mali/out-g29p1-<flavor>/bifrost_kbase.ko). Until 2026-12-06 this
# copy was a manual step; a forgotten copy shipped a kbase built for an older kernel config ("this_module section
# size must match", Exec format error) in the first Mali image.
O=<project>/mods/kernel/mali/out-g29p1-${KFLAVOR:-android}
if [ -f $M/bifrost_kbase.ko ] && [ $M/bifrost_kbase.ko -nt $KT/arch/arm64/boot/Image ]; then
  mkdir -p $O && install -m 0644 $M/bifrost_kbase.ko $O/bifrost_kbase.ko && echo "copied to $O ($(sha256sum $O/bifrost_kbase.ko | cut -c1-12))"
else
  echo "NOT copied: $M/bifrost_kbase.ko missing or older than the kernel Image"; exit 1
fi

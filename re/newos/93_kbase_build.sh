#!/bin/bash
# Build the Rockchip g29p1 kbase as an out-of-tree module against our H713 Linux 6.18.38 build (in the container).
# Work copy: kbase-g29p1/work (pristine source stays in kbase-g29p1/rk). Log: kbase-g29p1/build.log
set -e
B=~/build/h713/kbase-g29p1
[ -d $B/work ] || { mkdir -p $B/work; cp -a $B/rk/drivers $B/rk/include $B/work/; }
K=/work/mainline/build/$(basename $(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1))
podman start h713-build >/dev/null
podman exec -w /work/kbase-g29p1/work/drivers/gpu/arm/bifrost h713-build bash -c "
  make KDIR=$K ARCH=arm64 LLVM=1 -j\$(nproc) -k \
    CONFIG_MALI_BIFROST=m CONFIG_MALI_PLATFORM_NAME=devicetree CONFIG_MALI_BIFROST_GATOR_SUPPORT=n \
    CONFIG_MALI_TRACE_POWER_GPU_WORK_PERIOD=n \
    EXTRA_CFLAGS='-I/work/kbase-g29p1/work/include' 2>&1" > $B/build.log || true
podman kill h713-build >/dev/null 2>&1 || true
echo "errors: $(grep -c ' error: ' $B/build.log)  warnings-as-errors: $(grep -c 'Werror' $B/build.log)"
grep -E ' error: ' $B/build.log | sed -E 's#/work/kbase-g29p1/work/##' | sort | uniq -c | sort -rn | head -40
ls -la $B/work/drivers/gpu/arm/bifrost/*.ko 2>/dev/null || echo "no .ko yet"
tail -5 $B/build.log

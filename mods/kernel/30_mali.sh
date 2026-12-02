#!/bin/bash
# Build Mali kbase (default r38p2) against the stock-kernel kit. arg1 = platform name (default devicetree)
. <project>/mods/kernel/env.sh
VER=${VER:-r38p2}; PLAT=${1:-devicetree}
W=$KB/build/mali-$VER; rm -rf $W; mkdir -p $W
cp -a $KB/src/mali-$VER/kernel $W/
[ -d <project>/mods/kernel/mali/overlay-$VER ] && cp -a <project>/mods/kernel/mali/overlay-$VER/. $W/kernel/
for p in <project>/mods/kernel/mali/patches-$VER/*.patch; do
  [ -f "$p" ] || continue; (cd $W && patch -p1 -s < $p) || { echo "PATCH FAILED $p"; exit 1; }; echo "applied $(basename $p)"
done
SSP="-fplugin-arg-arm_ssp_per_task_plugin-tso=1 -fplugin-arg-arm_ssp_per_task_plugin-offset=24"
cd $W/kernel/drivers/gpu/arm/midgard
make KDIR=$KDIR KCFLAGS="$SSP" HOSTCFLAGS="$HOSTCFLAGS" HOSTCXXFLAGS="$HOSTCXXFLAGS" \
  CONFIG_MALI_MIDGARD=m CONFIG_MALI_PLATFORM_NAME=$PLAT CONFIG_MALI_GATOR_SUPPORT=n \
  CONFIG_MALI_DEVFREQ=n CONFIG_MALI_MIDGARD_DVFS=n CONFIG_MALI_KUTF=n -j8 > $KB/mali-$VER.log 2>&1
echo "exit $?"; grep -E "error:|Error [0-9]|undefined!|WARNING: modpost" $KB/mali-$VER.log | sort | uniq -c | sort -rn | head -40
ls -la mali_kbase.ko 2>/dev/null

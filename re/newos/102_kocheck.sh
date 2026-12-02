#!/bin/bash
# Verify a built kbase module against our 6.18 kernel: vermagic, modpost, undefined symbols vs Module.symvers.
# usage: 102_kocheck.sh [r47p0|g29p1]
case ${1:-r47p0} in
  r47p0) B=~/build/h713/kbase-r47p0; KO=$B/work/drivers/gpu/arm/midgard/mali_kbase.ko ;;
  g29p1) B=~/build/h713/kbase-g29p1; KO=$B/work/drivers/gpu/arm/bifrost/bifrost_kbase.ko ;;
esac
K=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1)
file -b $KO | cut -c1-80; stat -c '%s bytes' $KO; sha256sum $KO | cut -c1-16
modinfo $KO | grep -E '^(vermagic|version|license|depends|name|description)' | head -8
echo "== modpost messages"; grep -E 'WARNING: modpost|undefined!|ERROR: modpost' $B/build.log | head
echo "== undefined symbols not exported by our kernel"
nm -u $KO | awk '{print $2}' | sort -u > /tmp/und.txt
awk '{print $2}' $K/Module.symvers | sort -u > /tmp/exp.txt
comm -23 /tmp/und.txt /tmp/exp.txt | head -20; echo "undefined: $(wc -l < /tmp/und.txt), missing from exports: $(comm -23 /tmp/und.txt /tmp/exp.txt | wc -l)"
echo "== any rockchip symbol left in the module?"; nm $KO | grep -ciE 'rockchip|rk_pm|pvtm|wake_lock'
echo "== compiler warnings ($(grep -c 'warning:' $B/build.log))"; grep -oE 'warning: .*\[-W[a-z0-9-]+\]' $B/build.log | sed -E 's/.*\[(-W[a-z0-9-]+)\]/\1/' | sort | uniq -c | sort -rn | head

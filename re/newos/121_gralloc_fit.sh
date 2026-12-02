#!/bin/bash
# How well do Arm's stable-C mapper + allocator V2 (Amlogic tree) fit the Rockchip gralloc base?
G=~/build/h713/gralloc; RK=$G/rk-lineage; AM=$G/aml; AR=$G/arm-r41p0
cd $G
echo "== stablec mapper + aidl 2.x files"; (cd $AM && find src/stablec service/aidl/2.x src/aidl -type f | xargs wc -l | sort -n | tail -25)
echo "== headers the stablec mapper includes (local)"; grep -rhoE '#include ["<][^">]+[">]' $AM/src/stablec | sort | uniq -c | sort -rn | head -40
echo "== core functions it calls that Rockchip's core lacks"
syms=$(grep -rhoE '\b(mali_gralloc|gralloc_|get_metadata|set_metadata|import_buffer|free_buffer|lock|unlock|validate|mapper_common|allocator)[a-z_0-9]*\(' $AM/src/stablec | sed 's/($//' | sort -u)
for s in $syms; do r=$(grep -rlw "$s" $RK/src --include=*.cpp --include=*.h | grep -v stablec | wc -l); [ "$r" = 0 ] && echo "  missing in rk: $s"; done
echo "== which upstream is the Rockchip base closest to? (src/core + src/allocator line diffs)"
for d in src/core src/allocator src/4.x src/aidl/1.x src/include include; do
  for ref in arm-r41p0 aml; do
    n=$(diff -r -x '*.bp*' $RK/$d $G/$ref/$d 2>/dev/null | grep -c '^[<>]'); printf '%-16s vs %-10s %6s changed lines\n' $d $ref $n
  done
done
echo "== private_handle_t layout (fields) rk / aml / arm"
for t in $RK $AM $AR; do f=$(grep -rl 'struct private_handle_t' $t/src --include=*.h | head -1); echo "-- $f"; awk '/struct private_handle_t[^;]*$/{p=1} p&&/^\s*(int|uint|u?int[0-9_]+t|uint64_t|off_t|void|plane_info_t|mali_|android_|buffer_|size_t|unsigned)/{print} p&&/^\};/{exit}' $f | sed -E 's/\s+/ /g' | head -60 > /tmp/ph.$(basename $t); wc -l < /tmp/ph.$(basename $t); done
echo "-- rk vs aml handle fields"; diff /tmp/ph.rk-lineage /tmp/ph.aml | head -30
echo "-- rk vs arm-r41p0 handle fields"; diff /tmp/ph.rk-lineage /tmp/ph.arm-r41p0 | head -30
echo "== arm.graphics AIDL versions"; ls $RK/interfaces/aidl* $AM/interfaces/aidl* 2>/dev/null | head; find $RK/interfaces $AM/interfaces -maxdepth 4 -type d -name '[0-9]' | sort

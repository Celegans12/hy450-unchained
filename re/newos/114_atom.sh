#!/bin/bash
UA=$(find ~/build/h713/kbase-r47p0/src/kernel/include -name mali_base_jm_kernel.h | head -1)
UB=$(find ~/build/h713/kbase-g29p1/rk/include -name mali_base_jm_kernel.h | head -1)
for f in $UA $UB; do echo "== $f"; awk '/^(typedef )?struct base_jd_atom_v2 \{/{p=1} p{print} p&&/^\}/{exit}' $f | grep -vE '^\s*\*|/\*\*' ; done
echo "== kernel-side handling of atom size / api version in g29p1"
B=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost
grep -nE 'renderpass_id|sizeof\(struct base_jd_atom|base_jd_atom_v2\)|stride' $B/mali_kbase_jd.c | head -15

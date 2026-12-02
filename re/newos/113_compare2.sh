#!/bin/bash
A=~/build/h713/kbase-r47p0/src/kernel/drivers/gpu/arm/midgard
B=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost
UB=$(find ~/build/h713/kbase-g29p1/rk/include -name mali_kbase_jm_ioctl.h)
echo "== UK 11.43..11.46 changelog"; awk '/\* 11\.4[3-6]:/{f=1} f&&/\*\//{exit} f' $UB
echo "== changed lines in JM core (excluding csf/ tests/ platform/ arbiter/)"
diff -ruN -x csf -x tests -x platform -x arbiter -x '*.bp' -x Kbuild -x Kconfig -x Makefile $A $B > /tmp/kd.diff
echo "+$(grep -c '^+[^+]' /tmp/kd.diff) / -$(grep -c '^-[^-]' /tmp/kd.diff) lines in $(grep -c '^diff ' /tmp/kd.diff) files"
grep '^diff ' /tmp/kd.diff | awk '{print $NF}' | sed "s#$B/##" | while read f; do echo "$(awk -v f="$f" 'BEGIN{n=0} $0 ~ "^diff .*"f"$"{on=1;next} /^diff /{on=0} on&&/^[-+][^-+]/{n++} END{print n}' /tmp/kd.diff) $f"; done | sort -rn | head -15
echo "== new kernel APIs used by g29p1 core (vs r47p0)"
for s in shrinker_alloc timer_delete hrtimer_setup fop_flags FOP_UNSIGNED_OFFSET remove_new set_movable_ops vm_flags_set; do printf '%-22s r47p0:%-4s g29p1:%s\n' $s $(grep -rc "$s" $A --include=*.[ch] | awk -F: '{s+=$2}END{print s}') $(grep -rc "$s" $B --include=*.[ch] | awk -F: '{s+=$2}END{print s}'); done
echo "== fault decoder sample"; sed -n '1,40p' $B/mmu/mali_kbase_mmu_faults_decoder.h | grep -E '^\s*\*|^[a-z]' | head -12

#!/bin/bash
# For each Nest r47p0 CVE diff: already applied (reverse dry-run OK) / applicable (forward dry-run OK) / neither.
S=~/build/h713/kbase-r47p0/src; C=$S/cve_patches
for d in $C/*.diff; do
  head -12 $d | grep -E '^(\+\+\+|---) ' | head -2 | tr '\n' ' '; echo
  st="neither"
  for root in $S $S/kernel $S/kernel/drivers/gpu/arm/midgard; do
    for p in 0 1 2 3 4 5 6; do
      if (cd $root && patch -p$p -R --dry-run -s -f < $d >/dev/null 2>&1); then st="ALREADY APPLIED (root=${root#$S} -p$p)"; break 2; fi
      if (cd $root && patch -p$p --dry-run -s -f < $d >/dev/null 2>&1); then st="NOT APPLIED, applies (root=${root#$S} -p$p)"; break 2; fi
    done
  done
  echo "$(basename $d): $st"
done

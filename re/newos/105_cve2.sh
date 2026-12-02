#!/bin/bash
C=~/build/h713/kbase-r47p0/src/cve_patches
for d in $C/*.diff; do
  echo "== $(basename $d) ($(wc -l < $d) lines)"; grep -E '^(diff --git|\+\+\+ )' $d | sed -E 's#.*/midgard/##' | sort -u | head -8
  grep -m3 -iE '^(Subject|title|desc|#)' $d
done

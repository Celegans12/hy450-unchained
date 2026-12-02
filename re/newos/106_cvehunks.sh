#!/bin/bash
# Per-hunk status of each Nest r47p0 CVE diff against the pristine r47p0 tree (dry runs only).
S=~/build/h713/kbase-r47p0/src; C=$S/cve_patches
head -25 $C/CVE-2024-1067.diff | grep -E '^(diff|---|\+\+\+)'
for d in 0671 1065 2937 3655 4607; do
  f=$C/CVE-2024-$d.diff
  echo "################ CVE-2024-$d  hunks: $(grep -c '^@@' $f)"
  echo "-- forward:"; (cd $S && patch -p2 --dry-run -f < $f 2>&1 | grep -vE '^checking file' | head -20)
  echo "-- reverse:"; (cd $S && patch -p2 -R --dry-run -f < $f 2>&1 | grep -vE '^checking file' | head -20)
done

#!/bin/bash
# Build only some modules of aosp_hy450_tv (fast once soong analysis is cached), then list the errors.
# Used to shake out compile errors in one pass before a full 162 build.
# usage: 164_aosp_build_targets.sh [module ...]   (default: the Panfrost Mesa modules + our own binaries)
cd ~/aosp17
T=${*:-"libgallium_dri hy450_btattach"}
L=~/aosp17/build-hy450-targets.log; echo "== targets start $(date): $T" > $L
source build/envsetup.sh >> $L 2>&1
lunch aosp_hy450_tv-cp2a-userdebug >> $L 2>&1 || { echo "== lunch failed" >> $L; tail -20 $L; exit 1; }
start=$(date +%s)
# no -k: siso mis-parses it. An unknown module name also shows up as "unknown target <tree>".
make $T -j10 >> $L 2>&1   # goals first, as in 162 ("make -j10 bootimage" failed with "unknown target <tree>" on 2026-12-03)
rc=$?
echo "== targets exit $rc after $(( ($(date +%s)-start)/60 )) min $(date)" >> $L
echo "== failed steps: $(grep -c '^FAILED: out' $L)"
grep -E "error:" $L | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c | sort -rn | head -40
exit $rc

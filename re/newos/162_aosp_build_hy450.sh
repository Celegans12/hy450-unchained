#!/bin/bash
# First build of our aosp_hy450_tv product (device/magcubic/hy450, kernel 6.18 + Mesa Panfrost).
# Log: ~/aosp17/build-hy450.log. -j10 (24 GB RAM + 48 GB swap).
cd ~/aosp17
P=${PRODUCT:-aosp_hy450_tv}; L=~/aosp17/build-$P.log; echo "== build start $(date)" > $L
free -g >> $L
source build/envsetup.sh >> $L 2>&1
lunch $P-cp2a-userdebug >> $L 2>&1 || { echo "== lunch failed" >> $L; tail -20 $L; exit 1; }
start=$(date +%s)
make bootimage systemimage vendorimage -j10 >> $L 2>&1
rc=$?
echo "== build exit $rc after $(( ($(date +%s)-start)/60 )) min $(date)" >> $L
ls -la $(get_build_var PRODUCT_OUT)/*.img >> $L 2>&1
du -sh out >> $L 2>&1
tail -25 $L
exit $rc

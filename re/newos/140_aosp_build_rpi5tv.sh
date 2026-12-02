#!/bin/bash
# Baseline build of raspberry-vanilla's unmodified Pi 5 TV product (README steps 5-7) to prove the toolchain.
# Log: ~/aosp17/build-rpi5tv.log. -j10 to fit 24 GB RAM + 16 GB swap.
cd ~/aosp17
L=~/aosp17/build-rpi5tv.log; echo "== build start $(date)" > $L
free -g >> $L
source build/envsetup.sh >> $L 2>&1
lunch aosp_rpi5_tv-cp2a-userdebug >> $L 2>&1 || { echo "== lunch failed" >> $L; tail -20 $L; exit 1; }
start=$(date +%s)
make bootimage systemimage vendorimage -j10 >> $L 2>&1
rc=$?
echo "== build exit $rc after $(( ($(date +%s)-start)/60 )) min $(date)" >> $L
ls -la out/target/product/rpi5/*.img >> $L 2>&1
du -sh out >> $L 2>&1
tail -25 $L
exit $rc

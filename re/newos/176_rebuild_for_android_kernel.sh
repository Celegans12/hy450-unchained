#!/bin/bash
# After an Android kernel change (151): rebuild the out-of-tree modules against the new tree and stage everything.
#   AIC8800 (build.sh aic8800, KERNEL_CONFIG=android) -> kbase g29p1 (mods/kernel/mali) -> 160 stage -> 161 install
set -o pipefail
cd ~/build/h713
podman start h713-build >/dev/null
podman exec -w /work h713-build bash -c "BOARD=hy450 KERNEL_CONFIG=android JOBS=${JOBS:-10} mainline/build/build.sh aic8800" \
  > mainline/build/log-aic8800-android.txt 2>&1; echo "aic8800 rc=$?"; grep "^\[build\]" mainline/build/log-aic8800-android.txt | tail -2
bash <project>/mods/kernel/mali/build-g29p1-mainline.sh > mainline/build/log-kbase-android.txt 2>&1; echo "kbase rc=$?"
grep -E "kernel tree|error|vermagic" mainline/build/log-kbase-android.txt | tail -4
modinfo -F vermagic <project>/mods/kernel/mali/out-g29p1-android/bifrost_kbase.ko
bash <project>/re/newos/160_stage_kernel.sh 2>&1 | tail -8; echo "stage rc=$?"
bash <project>/re/newos/161_install_hy450_tree.sh 2>&1 | tail -3; echo "install rc=$?"

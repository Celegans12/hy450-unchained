#!/bin/bash
# Remaining rockchip-named symbols (expected: our local stand-in stubs only), then save the module into the project.
set -e
KO=~/build/h713/kbase-g29p1/work/drivers/gpu/arm/bifrost/bifrost_kbase.ko
nm $KO | grep -iE 'rockchip|rk_pm|pvtm|wake_lock' || true
O=<project>/mods/kernel/mali/out-g29p1-mainline; mkdir -p $O
cp $KO $O/; cp ~/build/h713/kbase-g29p1/build.log $O/build.log
cd $O; sha256sum bifrost_kbase.ko > SHA256SUMS; cat SHA256SUMS

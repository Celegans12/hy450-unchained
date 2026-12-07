#!/bin/bash
# Build the HY450 6.18 kernel for the cable-only RAM test: KERNEL_CONFIG=ramtest
# (mods/mainline-hy450/ramtest/ramtest.config -> patches/kernel/board/ramtest.config: USB0 as an ACM + NCM
# gadget, console on ttyGS0). Outputs Image-ramtest.gz, h713-kernel-ramtest.fit, modroot.<hash>; then the
# AIC8800 Wi-Fi modules against the same tree. Other kernels (Debian, Android) are untouched.
set -o pipefail
cd ~/build/h713
cp <project>/mods/mainline-hy450/ramtest/ramtest.config mainline/patches/kernel/board/ramtest.config
podman start h713-build >/dev/null
time podman exec -w /work h713-build bash -c "BOARD=hy450 KERNEL_CONFIG=ramtest JOBS=${JOBS:-10} mainline/build/build.sh kernel" \
  > mainline/build/log-kernel-ramtest.txt 2>&1
echo "kernel rc=$?"
grep -E "^\[build\]|error:|Error |FAIL|refus|dropped" mainline/build/log-kernel-ramtest.txt | tail -20
time podman exec -w /work h713-build bash -c "BOARD=hy450 KERNEL_CONFIG=ramtest JOBS=${JOBS:-10} mainline/build/build.sh aic8800" \
  > mainline/build/log-aic8800-ramtest.txt 2>&1
echo "aic8800 rc=$?"
grep -E "^\[build\]|error:|Error |FAIL|refus" mainline/build/log-aic8800-ramtest.txt | tail -10
mkdir -p ~/build/h713/ramtest/aic && cp mainline/build/out/modules/aic8800_*.ko ~/build/h713/ramtest/aic/
# out/modules is shared: put the Android build back (160 stages it from there)
podman exec -w /work h713-build bash -c "BOARD=hy450 KERNEL_CONFIG=android JOBS=${JOBS:-10} mainline/build/build.sh aic8800" > mainline/build/log-aic8800-android.txt 2>&1
echo "android aic8800 rc=$?"
ls -la mainline/build/out/ | grep -i ramtest

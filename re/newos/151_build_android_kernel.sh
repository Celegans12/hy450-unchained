#!/bin/bash
# Build the HY450 6.18 kernel with the Android fragment (outputs Image-android.gz, h713-kernel-android.fit,
# modroot.<hash>). Same container and script as 38_build_kernel.sh; JOBS kept low to share the machine.
set -o pipefail
cd ~/build/h713
podman start h713-build >/dev/null
time podman exec -w /work h713-build bash -c "BOARD=hy450 KERNEL_CONFIG=android JOBS=${JOBS:-6} mainline/build/build.sh kernel" \
  > mainline/build/log-kernel-android.txt 2>&1
echo "rc=$?"
grep -E "^\[build\]|error:|Error |FAIL|refus|dropped" mainline/build/log-kernel-android.txt | tail -20
ls -la mainline/build/out/ | grep -i android

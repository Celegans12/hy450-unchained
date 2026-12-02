#!/bin/bash
set -o pipefail
cd ~/build/h713
time podman exec -w /work h713-build bash -c 'BOARD=hy450 mainline/build/build.sh kernel' > mainline/build/log-kernel.txt 2>&1
echo "rc=$?"
grep -E "^\[build\]|error|Error|FAIL|refus" mainline/build/log-kernel.txt | tail -15
ls -la mainline/build/out/

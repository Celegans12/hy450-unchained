#!/bin/bash
# Run ninja-to-soong for mesa3d-hy450 in the container; log to ~/build/h713/n2s-run.log
H=~/build/h713; W=/work
podman start h713-build >/dev/null
podman exec -w $W/n2s \
  -e N2S_TMP_PATH=$W/n2s-tmp -e N2S_NDK_PATH=$W/gpu-android \
  -e MESON="python3 $W/gpu-android/meson-1.12.1/meson.py" -e MESA_HOST_TOOLS=$W/gpu-android/host-tools \
  -e CARGO_HOME=$W/.cargo \
  h713-build bash -c 'mkdir -p $N2S_TMP_PATH; cargo run --release -- --aosp-path /work/n2s-aosp -a mesa3d-hy450' \
  > $H/n2s-run.log 2>&1
rc=$?
echo "rc=$rc"
grep -E "^error|error\[|Error:|FAILED|panicked" $H/n2s-run.log | head -20
tail -15 $H/n2s-run.log
ls $H/n2s-aosp/external/mesa3d-hy450/Android.bp 2>/dev/null && wc -l $H/n2s-aosp/external/mesa3d-hy450/Android.bp

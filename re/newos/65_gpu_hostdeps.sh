#!/bin/bash
cd ~/build/h713/gpu-android/mesa-26.3.1
cat subprojects/libdrm.wrap; ls subprojects | head -40
grep -nE -A4 "'(precomp-compiler|mesa-clc|install-precomp-compiler|tools)'" meson.options | head -40
podman start h713-build >/dev/null
podman exec h713-build bash -c 'id -u; dpkg -l | grep -E "llvm-20|libclang|libclc|spirv|glslang|libllvmspirv" | awk "{print \$2, \$3}"; ls /usr/lib/llvm-20/bin | head -50 | tr "\n" " "; echo; apt-cache policy libclc-20-dev llvm-spirv-20 libllvmspirvlib-20-dev libclang-20-dev glslang-tools 2>/dev/null | grep -E "^[a-z]|Candidate"'
podman kill h713-build >/dev/null 2>&1

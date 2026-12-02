#!/bin/bash
# Latest upstream versions (read-only HTTP) + what the build container offers.
echo "== Mesa releases (archive.mesa3d.org, newest 8)"
curl -fsSL https://archive.mesa3d.org/ | grep -oE 'mesa-[0-9]+\.[0-9]+\.[0-9]+(-rc[0-9]+)?\.tar\.xz' | sort -uV | tail -8
echo "== libdrm (newest 3)"
curl -fsSL https://dri.freedesktop.org/libdrm/ | grep -oE 'libdrm-[0-9]+\.[0-9]+\.[0-9]+\.tar\.xz' | sort -uV | tail -3
echo "== NDK (developer.android.com)"
curl -fsSL https://developer.android.com/ndk/downloads | grep -oE 'android-ndk-r[0-9]+[a-z]?(-beta[0-9])?-linux\.zip' | sort -uV | uniq | tail -4
curl -fsSL https://developer.android.com/ndk/downloads | grep -oE '[0-9a-f]{40}' | head -4
echo "== project's mesa recipe"
grep -nE 'MESA_VERSION|mesa-[0-9]|sha256|-D[a-z-]+=' ~/build/h713/rootfs/mesa/build-mesa.sh | head -40
ls ~/build/h713/rootfs/mesa
echo "== container tools"
podman start h713-build >/dev/null
podman exec h713-build bash -c 'for t in meson ninja clang python3 bison flex glslangValidator pkg-config cmake; do printf "%-18s %s\n" $t "$($t --version 2>&1 | head -1)"; done; python3 -c "import mako,yaml;print(\"mako\",mako.__version__,\"yaml ok\")"; pip --version 2>&1|head -1; df -h /work | tail -1'
podman kill h713-build >/dev/null 2>&1

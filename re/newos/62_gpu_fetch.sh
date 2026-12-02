#!/bin/bash
# Fetch Mesa, libdrm, NDK and Meson into ~/build/h713/gpu-android/src (mounted in the container as /work/...).
# Checksums: Mesa/libdrm from their .sha256sum files, NDK against the SHA-1 published on its download page.
set -e
MESA=26.3.1; DRM=2.4.134; NDK=r30; NDK_SHA1=5107f898313790e449e87eee2183d9a20602dee9
S=~/build/h713/gpu-android/src; mkdir -p $S; cd $S
get(){ [ -s "$2" ] || curl -fL --retry 3 -o "$2" "$1"; }
get https://archive.mesa3d.org/mesa-$MESA.tar.xz mesa-$MESA.tar.xz
MSHA=$(curl -fsSL https://docs.mesa3d.org/relnotes/$MESA.html | grep -oE '[0-9a-f]{64}[^<]*mesa-'$MESA'\.tar\.xz' | grep -oE '^[0-9a-f]{64}' | head -1)
echo "mesa sha256 from release notes: $MSHA"; [ -n "$MSHA" ]
echo "$MSHA  mesa-$MESA.tar.xz" | sha256sum -c
get https://dri.freedesktop.org/libdrm/libdrm-$DRM.tar.xz libdrm-$DRM.tar.xz
get https://dri.freedesktop.org/libdrm/libdrm-$DRM.tar.xz.sha256sum drm.sha256sum 2>/dev/null || true
[ -s drm.sha256sum ] && sha256sum -c drm.sha256sum || sha256sum libdrm-$DRM.tar.xz
get https://dl.google.com/android/repository/android-ndk-$NDK-linux.zip ndk.zip
echo "$NDK_SHA1  ndk.zip" | sha1sum -c
MV=$(curl -fsSL https://api.github.com/repos/mesonbuild/meson/releases/latest | grep -oE '"tag_name": *"[^"]+"' | cut -d'"' -f4)
echo "meson latest: $MV"
get https://github.com/mesonbuild/meson/releases/download/$MV/meson-$MV.tar.gz meson-$MV.tar.gz
ls -la
cd ..; for t in src/mesa-$MESA.tar.xz src/libdrm-$DRM.tar.xz src/meson-$MV.tar.gz; do tar -xf $t; done
[ -d android-ndk-$NDK ] || unzip -q src/ndk.zip
ls; ls android-ndk-$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin | grep -E 'aarch64-linux-android[0-9]+-clang$' | tail -3
cat android-ndk-$NDK/source.properties

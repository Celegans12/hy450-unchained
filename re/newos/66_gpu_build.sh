#!/bin/bash
# Build Mesa 26.3.1 (Panfrost GLES + PanVK Vulkan + GBM) for Android 17 (API 37) arm64 with NDK r30,
# libdrm 2.4.134, Meson 1.12.1, inside the h713-build container. Log: gpu-android/build.log
set -e
G=~/build/h713/gpu-android; W=/work/gpu-android
MESA=26.3.1; DRM=2.4.134; MV=1.12.1; API=37
podman start h713-build >/dev/null
echo "== host packages (container, as root)"
podman exec -u root h713-build bash -c 'export DEBIAN_FRONTEND=noninteractive; P="libclc-20-dev llvm-spirv-20 libllvmspirvlib-20-dev libclang-20-dev spirv-tools"; dpkg -s $P >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq $P >/dev/null); ls /usr/lib/x86_64-linux-gnu/pkgconfig | grep -i spirv; dpkg -l $P | tail -5 | awk "{print \$2,\$3}"'

echo "== libdrm $DRM into Mesa's subprojects (wrap pinned 2.4.133)"
WSHA=$(curl -fsSL https://wrapdb.mesonbuild.com/v2/releases.json | python3 -c "import json,sys;d=json.load(sys.stdin);print(' '.join(d.get('libdrm',{}).get('versions',[])[:3]))" || true)
echo "wrapdb libdrm versions: $WSHA"
DSHA=$(sha256sum $G/src/libdrm-$DRM.tar.xz | cut -c1-64)
mkdir -p $G/mesa-$MESA/subprojects/packagecache; cp $G/src/libdrm-$DRM.tar.xz $G/mesa-$MESA/subprojects/packagecache/
sed -i -e "s/2\.4\.133/$DRM/g" -e "s/^source_hash = .*/source_hash = $DSHA/" -e '/^source_fallback_url/d' -e '/^wrapdb_version/d' $G/mesa-$MESA/subprojects/libdrm.wrap
cat $G/mesa-$MESA/subprojects/libdrm.wrap | head -5

NDK=$W/android-ndk-r30/toolchains/llvm/prebuilt/linux-x86_64
cat > $G/android-aarch64.ini <<EOF
[binaries]
ar = '$NDK/bin/llvm-ar'
c = ['$NDK/bin/aarch64-linux-android$API-clang', '-mcpu=cortex-a53']
cpp = ['$NDK/bin/aarch64-linux-android$API-clang++', '-mcpu=cortex-a53', '-fno-exceptions', '-fno-unwind-tables', '-fno-asynchronous-unwind-tables', '--start-no-unused-arguments', '-static-libstdc++', '--end-no-unused-arguments']
c_ld = 'lld'
cpp_ld = 'lld'
strip = '$NDK/bin/llvm-strip'
pkg-config = 'false'

[host_machine]
system = 'android'
cpu_family = 'aarch64'
cpu = 'cortex-a53'
endian = 'little'
EOF

MESON="python3 $W/meson-$MV/meson.py"
podman exec -w $W/mesa-$MESA h713-build bash -c "set -e
echo '== stage 1: host compilers (mesa_clc, panfrost precomp)'
[ -x $W/host-tools/bin/mesa_clc ] || {
  rm -rf build-host
  $MESON setup build-host --prefix=$W/host-tools -Dbuildtype=release -Dstrip=true \
    -Dplatforms= -Dgallium-drivers= -Dvulkan-drivers= -Dglx=disabled -Degl=disabled -Dgbm=disabled -Dopengl=false -Dgles1=disabled -Dgles2=disabled \
    -Dmesa-clc=enabled -Dinstall-mesa-clc=true -Dtools=panfrost -Dprecomp-compiler=enabled -Dinstall-precomp-compiler=true \
    -Dllvm=enabled -Dshared-llvm=enabled -Dallow-fallback-for=libdrm -Dvideo-codecs= -Dbuild-tests=false -Dxmlconfig=disabled -Dzstd=disabled > host-setup.log 2>&1 || { tail -40 host-setup.log; exit 1; }
  ninja -C build-host > host-build.log 2>&1 || { tail -40 host-build.log; exit 1; }
  $MESON install -C build-host >/dev/null
}
ls $W/host-tools/bin
export PATH=$W/host-tools/bin:\$PATH
echo '== stage 2+3: libdrm + Mesa for Android API $API'
rm -rf build-android
$MESON setup build-android --cross-file $W/android-aarch64.ini --prefix=/vendor --libdir=lib64 -Dbuildtype=release \
  -Dplatforms=android -Dplatform-sdk-version=$API -Dandroid-stub=true -Dandroid-libbacktrace=disabled \
  -Dgallium-drivers=panfrost -Dvulkan-drivers=panfrost -Degl=enabled -Dgles1=enabled -Dgles2=enabled -Dgbm=enabled \
  -Dllvm=disabled -Dallow-fallback-for=libdrm -Dmesa-clc=system -Dprecomp-compiler=system \
  -Dxmlconfig=disabled -Dzstd=disabled -Dvideo-codecs= -Dbuild-tests=false -Dvalgrind=disabled -Dlibunwind=disabled \
  > android-setup.log 2>&1 || { tail -60 android-setup.log; exit 1; }
sed -n '/Configuration/,/User defined/p' android-setup.log | head -60
ninja -C build-android > android-build.log 2>&1 || { grep -m5 -B2 -A8 'error' android-build.log; exit 1; }
rm -rf $W/out && DESTDIR=$W/out $MESON install -C build-android > /dev/null
find $W/out -type f | sort
"
podman kill h713-build >/dev/null 2>&1 || true

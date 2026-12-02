#!/bin/bash
# Prepare and run ninja-to-soong for Mesa 26.3.1 Panfrost (HY450) inside the h713-build container.
#  - n2s copy        : ~/build/h713/n2s            (/work/n2s)    + our project mesa3d_hy450.rs
#  - fake AOSP root  : ~/build/h713/n2s-aosp       (/work/n2s-aosp/external/mesa3d-hy450 = upstream 26.3.1, git)
#  - host tools      : ~/build/h713/gpu-android/host-tools (mesa_clc, panfrost precomp)
#  - result          : copied by the caller into ~/aosp17/external/mesa3d-hy450
set -e
H=~/build/h713; W=/work; P=<project>/mods/android-hy450/n2s
MESA=26.3.1; DRM=2.4.134; MV=1.12.1
MESON="python3 $W/gpu-android/meson-$MV/meson.py"

echo "== n2s copy + project"
rm -rf $H/n2s && cp -a ~/aosp17/external/rust/ninja-to-soong $H/n2s && rm -rf $H/n2s/.git && rm -f $H/n2s/Cargo.lock   # cargo 1.75 cannot read lockfile v4
cp $P/mesa3d_hy450.rs $H/n2s/src/project/
grep -q Mesa3DHy450 $H/n2s/src/project.rs || sed -i 's/^\(\s*\)(Mesa3DRpi, mesa3d_rpi),/&\n\1(Mesa3DHy450, mesa3d_hy450),/' $H/n2s/src/project.rs
grep -n "Mesa3D" $H/n2s/src/project.rs
mkdir -p $H/n2s/scripts/mesa3d-hy450
cp $P/gen-ninja.sh $H/n2s/scripts/mesa3d-hy450/
sed 's/\[.ccache., /[/' $H/n2s/scripts/mesa3d-rpi/aosp-aarch64.template > $H/n2s/scripts/mesa3d-hy450/aosp-aarch64.template
grep -E "^c |^cpp " $H/n2s/scripts/mesa3d-hy450/aosp-aarch64.template

echo "== fake AOSP root with pristine Mesa $MESA"
S=$H/n2s-aosp/external/mesa3d-hy450
rm -rf $H/n2s-aosp && mkdir -p $(dirname $S)
tar -xf $H/gpu-android/src/mesa-$MESA.tar.xz -C $(dirname $S) && mv $(dirname $S)/mesa-$MESA $S
mkdir -p $S/subprojects/packagecache && cp $H/gpu-android/src/libdrm-$DRM.tar.xz $S/subprojects/packagecache/
DSHA=$(sha256sum $H/gpu-android/src/libdrm-$DRM.tar.xz | cut -c1-64)
sed -i -e "s/2\.4\.133/$DRM/g" -e "s/^source_hash = .*/source_hash = $DSHA/" -e '/^source_fallback_url/d' -e '/^wrapdb_version/d' $S/subprojects/libdrm.wrap
(cd $S && git init -q && git add -A && git -c user.name=n2s -c user.email=n2s@localhost commit -qm "mesa $MESA" && git log --oneline | head -1)

echo "== host tools (mesa_clc, precomp) in the container"
podman start h713-build >/dev/null
podman exec -u root h713-build bash -c 'export DEBIAN_FRONTEND=noninteractive; P="libclc-20-dev llvm-spirv-20 libllvmspirvlib-20-dev libclang-20-dev spirv-tools glslang-tools python3-mako python3-yaml python3-packaging gettext-base"; dpkg -s $P >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq $P >/dev/null); echo host deps ok'
podman exec -w $W/gpu-android/mesa-$MESA h713-build bash -c "set -e
[ -x $W/gpu-android/host-tools/bin/mesa_clc ] || {
  rm -rf build-host
  $MESON setup build-host --prefix=$W/gpu-android/host-tools -Dbuildtype=release -Dstrip=true \
    -Dplatforms= -Dgallium-drivers= -Dvulkan-drivers= -Dglx=disabled -Degl=disabled -Dgbm=disabled -Dopengl=false -Dgles1=disabled -Dgles2=disabled \
    -Dmesa-clc=enabled -Dinstall-mesa-clc=true -Dtools=panfrost -Dprecomp-compiler=enabled -Dinstall-precomp-compiler=true \
    -Dllvm=enabled -Dshared-llvm=enabled -Dallow-fallback-for=libdrm -Dvideo-codecs= -Dbuild-tests=false -Dxmlconfig=disabled -Dzstd=disabled > host-setup.log 2>&1 || { tail -40 host-setup.log; exit 1; }
  ninja -C build-host > host-build.log 2>&1 || { tail -40 host-build.log; exit 1; }
  $MESON install -C build-host >/dev/null
}
ls $W/gpu-android/host-tools/bin"
echo "setup done"

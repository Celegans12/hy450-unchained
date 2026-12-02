#!/bin/bash
# Fetch the newer 64-bit G31 blobs (single files, pinned commits) and read what they really are. Nothing is run.
D=~/fwdl/g31-blobs; mkdir -p $D; cd $D
K=https://github.com/khadas/android_vendor_amlogic_common_gpu-lib/raw/2b21dbb2c50078eaf81550c52b830c750e874867/dvalin_ion
R=https://github.com/TinkerBoard-Android/rockchip-android-vendor-rockchip-common/raw/d7c0fc5cf5f1f661a7c1ef963da2225d44d87322/gpu/MaliTDVx/lib/arm64/libGLES_mali.so
get(){ [ -s "$2" ] || curl -fsSL -o "$2" "$1"; }
get $K/libGLES_mali_default_8a_64-t-r44p0.so aml-r44p0-t-64.so
get $K/libGLES_mali_default_8a_64-s-r44p0.so aml-r44p0-s-64.so
get $R rk3326-g15p0-a14-64.so
H=~/fwdl/h618-t95/tree/vendor/lib64/egl/libGLES_mali.so
for f in aml-r44p0-t-64.so aml-r44p0-s-64.so rk3326-g15p0-a14-64.so $H; do
  echo "=================== $(basename $f) ($(dirname $f | sed "s#$HOME#~#"))"
  file -b $f | cut -c1-60; stat -c '%s bytes' $f; sha256sum $f | cut -c1-16
  strings -a $f | grep -E '^OpenGL ES [0-9].*v1\.|^OpenGL ES-CM|^[rg][0-9]+p[0-9]+-[0-9]+[a-z]+[0-9]|Bifrost-"|Mali-G31|^Vulkan|Mali OpenCL' | sort -u | head -6
  echo "NEEDED: $(readelf -d $f | awk '/NEEDED/{gsub(/[\[\]]/,"",$5);printf "%s ",$5}')"
  echo "dev paths: $(strings -a $f | grep -oE '^/dev/[a-z_/0-9]+' | sort -u | tr '\n' ' ')"
  echo "Vulkan entry (vk_icdGetInstanceProcAddr/vkGetInstanceProcAddr/HMI): $(readelf -Ws --dyn-syms $f | grep -cE ' (vk_icdGetInstanceProcAddr|vkGetInstanceProcAddr|HMI)$')  OpenCL (clGetPlatformIDs): $(readelf -Ws --dyn-syms $f | grep -c ' clGetPlatformIDs$')"
  echo "gralloc coupling: $(strings -a $f | grep -oiE 'gralloc[a-z0-9_@.]*|private_handle_t|IMapper|mapper@[0-9.]+|allocator@[0-9.]+|AIMapper|libgralloctypes|arm\.graphics[a-z0-9_.@]*|vendor\.arm[a-z0-9_.@]*|rockchip[a-z0-9_.]*|amlogic[a-z0-9_.]*' | sort -u | head -12 | tr '\n' ' ')"
  echo "dma heaps: $(strings -a $f | grep -oiE 'dma_heap[a-z_/0-9-]*|system-uncached|linux,cma|ion_[a-z_]+' | sort -u | head -6 | tr '\n' ' ')"
  echo "UK/kbase strings: $(strings -a $f | grep -iE 'kbase|uk version|UK_VERSION|version_check|csf|mali_base_' | sort -u | head -4 | tr '\n' '|')"
done

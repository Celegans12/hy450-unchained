#!/bin/bash
# Inspect the H616/H618 Android 12 Mali blob (64-bit + 32-bit), gralloc, vulkan, and the kbase it was paired with.
D=~/fwdl/h618-t95; V=$D/tree/vendor; S=~/ota-work/tree/new/vendor
for f in $V/lib64/egl/libGLES_mali.so $V/lib/egl/libGLES_mali.so $V/lib/hw/vulkan.apollo.so; do
  echo "== $f"; file -b $f | cut -c1-70; stat -c %s $f; sha256sum $f | cut -c1-16
  strings -a $f | grep -E '^OpenGL ES [0-9]|^v1\.[rg][0-9]+p[0-9]|[rg][0-9]+p[0-9]-[0-9]+[a-z]+[0-9]|Vulkan [0-9]|VK_VERSION|DDK' | sort -u | head -6
  readelf -d $f | awk '/NEEDED/{gsub(/[\[\]]/,"",$5);printf "%s ",$5}'; echo
done
echo "== does the 64-bit blob also carry Vulkan / OpenCL entry points?"
for s in vkCreateInstance vk_icdGetInstanceProcAddr clGetPlatformIDs eglGetProcAddress; do printf "%-28s %s\n" $s "$(readelf -Ws --dyn-syms $V/lib64/egl/libGLES_mali.so | grep -c " $s$")"; done
echo "== same check on our stock r20p0 blob"
for s in vkCreateInstance vk_icdGetInstanceProcAddr clGetPlatformIDs; do printf "%-28s %s\n" $s "$(readelf -Ws --dyn-syms $S/lib/egl/libGLES_mali.so | grep -c " $s$")"; done
echo "== kbase UK version the blob requests (ioctl version check strings)"
strings -a $V/lib64/egl/libGLES_mali.so | grep -iE 'kbase|uk_version|ioctl version|/dev/mali|dma_heap|/dev/ion' | sort -u | head -12
echo "== gralloc (64-bit): deps and memory path"
G=$V/lib64/hw/gralloc.apollo.so; readelf -d $G | awk '/NEEDED/{gsub(/[\[\]]/,"",$5);printf "%s ",$5}'; echo
strings -a $G | grep -iE '/dev/(ion|dma_heap)|dma_heap|ion_alloc|system-uncached|reserved|heap' | sort -u | head -12
ls $V/lib64 | grep -iE 'ion|dmabufheap|gralloc|mapper|allocator' ; ls $V/bin/hw | grep -iE 'gralloc|allocator|mapper|composer'
echo "== kernel side: mali module + kernel version"
find $D/tree -name '*.ko' | grep -iE 'mali|gpu' ; python3 -I <project>/re/newos/lp_extract.py $D/work/super.raw $D/work vendor_dlkm_a >/dev/null
mkdir -p $D/tree/dlkm; debugfs -R "rdump / $D/tree/dlkm" $D/work/vendor_dlkm_a.img >/dev/null 2>&1; find $D/tree/dlkm -name '*.ko' | grep -iE 'mali|gpu|kbase'
K=$(find $D/tree/dlkm -name '*.ko' | head -1); modinfo $K 2>/dev/null | grep vermagic
for k in $(find $D/tree/dlkm -name '*mali*.ko' -o -name '*kbase*.ko'); do strings -a $k | grep -E '^[rg][0-9]+p[0-9]+-[0-9a-z]+$|r[0-9]+p[0-9]+-[0-9]+rel' | sort -u | head -3; done

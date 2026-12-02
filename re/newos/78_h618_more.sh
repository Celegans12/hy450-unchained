#!/bin/bash
# Vulkan HAL symbol (HMI) in the blobs, /dev/ion use inside the blob itself, gralloc handle magic vs ours.
V=~/fwdl/h618-t95/tree/vendor; S=~/ota-work/tree/new/vendor
for f in $V/lib64/egl/libGLES_mali.so $V/lib/egl/libGLES_mali.so $S/lib/egl/libGLES_mali.so; do
  printf '%-60s HMI:%s vkGetInstanceProcAddr:%s vulkan-strings:%s\n' $f \
   "$(readelf -Ws --dyn-syms $f | grep -cw HMI)" "$(readelf -Ws --dyn-syms $f | grep -cw vkGetInstanceProcAddr)" "$(strings -a $f | grep -c '^VK_KHR_')"
done
cmp $V/lib/hw/vulkan.apollo.so $V/lib/egl/libGLES_mali.so && echo "vulkan.apollo.so (32-bit) == lib/egl/libGLES_mali.so"
ls -la $V/lib64/hw | grep -i vulkan || echo "no 64-bit vulkan.apollo.so"
grep -rhE 'vulkan|hwui' $V/build.prop $V/etc/permissions/*.xml 2>/dev/null | head
echo "== /dev/ion and dma-buf strings: 64-bit blob vs stock 32-bit"
for f in $V/lib64/egl/libGLES_mali.so $S/lib/egl/libGLES_mali.so; do echo "-- $f"; strings -a $f | grep -E '^/dev/|ion_|ION|dma_buf|DMA_BUF|sunxi' | sort -u | head -10; done
echo "== gralloc private handle: layout hints (sizes/magics) - H616 64-bit vs our stock 32-bit gralloc"
for g in $V/lib64/hw/gralloc.apollo.so $S/lib/hw/gralloc.*.so; do echo "-- $g"; strings -a $g | grep -iE 'private_handle|magic|sNumFds|sNumInts|version' | sort -u | head -6; done
ls $S/lib/hw | grep -iE 'gralloc|vulkan|hwcomposer'

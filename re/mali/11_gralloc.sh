#!/bin/bash
cd ~/ota-work/vendorlibs/lib/hw
for f in gralloc.ares.so gralloc.default.so; do echo "== $f"; ls -la $f; readelf -d $f | grep NEEDED; strings -a $f | grep -iE "version|magic|private|attr|r[0-9]+p[0-9]|share_attr|afbc|drm_heap|dma_heap|ion|mali" | sort -u | head -40; done

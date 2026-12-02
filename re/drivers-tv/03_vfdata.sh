#!/bin/bash
V=~/ota-work/vendorlibs/lib/modules
arm-linux-gnueabi-objdump -s -j .data -j .rodata $V/vf-test.ko
arm-linux-gnueabi-readelf -rW $V/vf-test.ko | sed -n '/rel.data/,/^$/p'
echo ==== dma-buf-te
arm-linux-gnueabi-objdump -s -j .data $V/dma-buf-test-exporter.ko | head -30
arm-linux-gnueabi-readelf -rW $V/dma-buf-test-exporter.ko | sed -n '/rel.data/,/^$/p'

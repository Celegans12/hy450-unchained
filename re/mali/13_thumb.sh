#!/bin/bash
arm-linux-gnueabi-objdump -d -M force-thumb --start-address=0x$1 --stop-address=0x$2 ~/ota-work/vendorlibs/lib/egl/libGLES_mali.so | tail -n +7

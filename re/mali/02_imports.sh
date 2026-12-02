#!/bin/bash
cd ~/ota-work/vendorlibs/lib
O=<project>/re/mali
r2 -q -e bin.relocs.apply=true -c 'ii' egl/libGLES_mali.so > $O/r2_imports.txt 2>/dev/null
grep -E " (ioctl|getenv|open|__open_2|dlopen|dlsym|fopen|access|stat|mmap|mmap64|socket|connect)$" $O/r2_imports.txt

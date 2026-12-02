#!/bin/bash
cd ~/ota-work/vendorlibs/lib
L=egl/libGLES_mali.so
O=<project>/re/mali
readelf -d $L > $O/readelf_d.txt
readelf -h -S $L > $O/readelf_hS.txt
readelf --dyn-syms -W $L > $O/dynsyms.txt
arm-linux-gnueabi-objdump -d $L > $O/libGLES_mali.dis 2>/dev/null
strings -a $L > $O/strings_all.txt
wc -l $O/*.txt $O/libGLES_mali.dis

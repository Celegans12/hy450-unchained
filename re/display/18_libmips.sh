#!/bin/bash
D=~/ota-work/vendorlibs
strings -n 4 $D/lib/libmips.so | grep -vE '^_Z|^\.|^__' | sed -n '1,400p' | grep -vE '^(lib|LIB)' | head -220

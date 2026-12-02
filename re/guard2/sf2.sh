#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e bin.relocs.apply=true -e scr.color=0 -c 'aa; aar; e search.in=io.maps; f~keystone; izz~keystone; ' $F 2>/dev/null | head -40

#!/bin/bash
L=~/ota-work/re-display/libsurfaceflinger.so
nm -D --undefined-only $L | grep -i "property\|SetProperty\|GetProperty" 
# find which function references the ltx string: use r2 with full xref on string address
timeout 550 r2 -q -e bin.cache=true -c 'aaa; axt 0x5440f; axt @@ str.*keystone*' $L 2>/dev/null | grep -v "^$" | head -30

#!/bin/bash
# What does the g15p0 64-bit blob need from gralloc? Imports from mapper/allocator/gralloctypes, metadata types,
# private_handle hints, dlopen'd libraries and properties.
F=~/fwdl/g31-blobs/rk3326-g15p0-a14-64.so
echo "== NEEDED"; readelf -d $F | awk '/NEEDED/{gsub(/[\[\]]/,"",$5);print "  "$5}'
echo "== imported symbols from graphics/hidl/binder libs (demangled, grouped)"
readelf -Ws --dyn-syms $F | awk '$7=="UND"{print $8}' | sed 's/@.*//' | c++filt | grep -E 'graphics|hidl|gralloc|Mapper|Allocator|aidl|binder|AHardwareBuffer|ANativeWindow|native_handle|AIBinder|IServiceManager|getService' | sed -E 's/\(.*//' | sort -u | head -60
echo "== AHardwareBuffer / native_handle API use"; readelf -Ws --dyn-syms $F | awk '$7=="UND"{print $8}' | sed 's/@.*//' | grep -E '^(AHardwareBuffer|native_handle|ANativeWindow)_' | sort -u | tr '\n' ' '; echo
echo "== metadata type names"; strings -a $F | grep -oE 'arm\.graphics\.[A-Za-z]+|android\.hardware\.graphics\.common\.[A-Za-z]+' | sort -u
echo "== dlopen / service names / props"; strings -a $F | grep -E '\.so$|@[0-9]\.[0-9]::|/default$|^vendor\.|^ro\.|^debug\.|persist\.' | grep -vE '^lib(c|m|dl)\.so$' | sort -u | head -40
echo "== private handle / gralloc private format hints"; strings -a $F | grep -iE 'private_handle|gralloc_buffer|mali_gralloc|gralloc_private|share_attr|attr_base|magic' | sort -u | head -15

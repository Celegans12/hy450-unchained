#!/bin/bash
for d in ~/ota-work/julyx/vendor ~/ota-work/vendorlibs; do find $d -name '*.so' -o -path '*bin*' -type f 2>/dev/null | xargs grep -l -a '/dev/mali' 2>/dev/null; done | sort -u
grep -n -E 'ro.hardware.egl|ro.opengles|gralloc|hwcomposer' ~/ota-work/julyx/vendor/build.prop 2>/dev/null

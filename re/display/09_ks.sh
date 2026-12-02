#!/bin/bash
D=~/ota-work/vendorlibs
ls $D/lib/hw $D/lib/modules | tr '\n' ' '; echo
echo "=== ge2d_dev.ko strings"
strings -n 4 $D/lib/modules/ge2d_dev.ko | grep -iE 'keys|corner|warp|trap|point|ks|coef|scal|mirror|attr|ioctl|lut|grid|bilin|interp|max|limit' | sort -u | head -120
echo "=== modinfo"; modinfo $D/lib/modules/ge2d_dev.ko 2>/dev/null | head
echo "=== who uses ge2d"
grep -rlas -- 'ge2d' $D | head -20
grep -rlas -iE 'trapez|corner' $D | head

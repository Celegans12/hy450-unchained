#!/bin/bash
# Module inventory: name, ELF class/machine, vermagic, version field, for ours + 3 newer images.
mi(){ for f in "$@"; do [ -f "$f" ] || continue; printf '%-28s %-8s %-60s ver=%s\n' "$(basename $f)" "$(readelf -h $f | awk -F: '/Machine/{gsub(/ /,"",$2);print $2}')" "$(modinfo -F vermagic $f 2>/dev/null)" "$(modinfo -F version $f 2>/dev/null)"; done; }
echo "#### OURS vendor/lib/modules + vendor_boot"; mi ~/ota-work/vendorlibs/lib/modules/*.ko ~/ota-work/fanmod/vb/x/lib/modules/*.ko | sort
echo "#### HY300Pro H713 May25 vendor"; mi $(find ~/fwdl/hy300pro_h713_apctv/drv/tree/vendor_a -name '*.ko') ~/fwdl/hy300pro_h713_apctv/drv/img/vbrd/lib/modules/*.ko | sort
for d in hy350max_20260113 hy450max_mf; do
 echo "#### $d vendor_dlkm/system_dlkm/vendor_boot"; T=~/fwdl/$d/work/tree
 mi $(find $T/vendor_dlkm_a $T/system_dlkm_a $T/vendor_a -name '*.ko') ~/fwdl/$d/drv/img/vbrd/lib/modules/*.ko | sort
done

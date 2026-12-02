#!/bin/bash
cd ~/fwdl
for d in hy450max_mf/work/tree hy350max_20260113/work/tree; do echo "== $d"; ls $d/*/ | head -60; du -sh $d/*; done
which lpunpack unpack_bootimg mkbootimg dtc
ls ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules 2>/dev/null | head; find ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a ~/fwdl/hy450max_mf/work/tree/system_dlkm_a -name '*.ko' | wc -l

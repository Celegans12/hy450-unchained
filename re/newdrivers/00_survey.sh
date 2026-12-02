#!/bin/bash
cd ~/fwdl
for d in hy450max_mf/work hy350max_20260113/work; do echo "== $d"; cat $d/lp_list.txt 2>/dev/null| head -30; ls $d/lp $d/tree $d/v* 2>/dev/null | head -60; done
ls -la hy300pro_h713_apctv/x hy300pro_h713_apctv/ex
ls hy350max_20260113/ex

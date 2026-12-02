#!/bin/bash
cd ~/build/h713
F=mainline/build/uboot-prove-fragments.sh
grep -q 'hy450:release' $F || sed -i '26s/hy300_2023:installer"/hy300_2023:installer hy450:release hy450:installer"/' $F
sed -n 26p $F
bash boards/check.sh 2>&1 | tail -1

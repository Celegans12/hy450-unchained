#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux
ls $R/mainline/external/ 2>&1 | head
ls $R/mainline/external/u-boot 2>&1 | head -5
cat $R/.gitmodules 2>/dev/null | head -20
head -8 $R/uboot-h713/SERIES.txt 2>/dev/null

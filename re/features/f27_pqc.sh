#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
sed -n 100,110p com/softwinner/PQControl.java; sed -n 155,170p com/softwinner/PQControl.java; sed -n 377,395p com/softwinner/PQControl.java
grep -n -E "static final int" com/softwinner/PQControl.java | head -40
T=~/ota-work/tree/july/vendor/etc/tvconfig
ls $T
grep -n -i -E "hdr|smart|game|lowlatency|\[" $T/pq_picturemode.ini | head -40

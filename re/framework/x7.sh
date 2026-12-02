#!/bin/bash
# Inventory vendor names in July framework/services decompiled trees
D=~/ota-work/julyx/fwjadx
R=<project>/re/framework
for j in services framework awbms pppoe-service ethernet-service; do echo "$j: $(find $D/$j/sources -name '*.java' | wc -l) files"; done
P='htc|hotack|softwinner|\bAw[A-Z]|Prj|hisi|magcubic|tpjz|keystone|hotel|/oem/|Hotack|HTC_|com\.htc|allwinner|sunxi|projector|zeasn|eshare|toofifi|triplesai|aodin'
cd $D
grep -rlE "$P" services/sources framework/sources awbms/sources pppoe-service/sources ethernet-service/sources > $R/x7_files.txt
wc -l $R/x7_files.txt
grep -rnoE "$P" services/sources framework/sources | awk -F: '{print $1}' | sort | uniq -c | sort -rn > $R/x7_filecounts.txt
head -80 $R/x7_filecounts.txt
# vendor class files by name
find services/sources framework/sources awbms/sources -name '*.java' | grep -iE "htc|hotack|softwinner|/Aw|Prj|hisi|magcubic|tpjz|keystone|hotel|allwinner|sunxi|Hdmi|Tv" | grep -v "android/media/tv\|server/tv/\|hdmi/" > $R/x7_vendorclasses.txt
cat $R/x7_vendorclasses.txt

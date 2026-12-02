#!/bin/bash
IMG=~/ota-work/apctv/lp/vendor_a.img
O=~/ota-work/wifibins; mkdir -p $O; cd $O
for d in /bin /bin/hw /lib /lib/hw /etc; do debugfs -R "ls -p $d" $IMG 2>/dev/null | awk -F/ '{print $6}' | grep -iE "wifi|wl|bt|blue|dom2|hwinfo|aic|wpa|hostapd|rtk|sprd|xradio|wireless|libwifi" | sed "s|^|$d/|"; done > list.txt
cat list.txt
while read f; do b=$(echo $f | tr / _); debugfs -R "dump $f $O/$b" $IMG >/dev/null 2>&1; done < list.txt
ls -la $O

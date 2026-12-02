#!/bin/bash
T=~/ota-work/tree/july/vendor
sed -n 1,22p $T/etc/tvconfig/pq_picturemode.ini
L=$(find $T/lib -name "libtvpq.so" | head -1)
strings -n 4 $L | grep -i -E "latency|game|pc_mode|pcmode|smart|hdr" | head -40
grep -i -E "latency|game|smart|memc|hdr" $T/etc/tvconfig/pqcontrol_config_setting.xml | head -20

#!/bin/bash
# Survey: modinfo, defined symbols, fops relocations for each TV/media module
V=~/ota-work/vendorlibs/lib/modules
F=~/ota-work/fanmod/vb/x/lib/modules
OUT=<project>/re/drivers-tv/01_survey.txt
: > $OUT
for m in $V/cpu_comm_dev.ko $V/mcu_comm_dev.ko $V/hidtvreg_dev.ko $V/bufmem_dev.ko $V/demux_dev.ko $V/ci_dev.ko $V/decd.ko $V/ge2d_dev.ko $V/tvutils.ko $V/vs_io_helper.ko $V/sunxi_dtmbip.ko $V/snd_alsa_trid.ko $V/dma-buf-test-exporter.ko $V/vf-test.ko $F/sunxi_tvtop.ko $F/sunxi-ve.ko $F/google-ve.ko $F/backlight.ko; do
  echo "################ $(basename $m) size=$(stat -c %s $m)" >> $OUT
  modinfo $m 2>/dev/null | grep -v '^vermagic\|^filename' >> $OUT
  echo "-- defined funcs/data" >> $OUT
  arm-linux-gnueabi-nm $m | grep -v ' U \| r __\| a ' | grep -v '__UNIQUE\|__crc\|__ksym' | sort -k3 >> $OUT
  echo "-- undefined (imports)" >> $OUT
  arm-linux-gnueabi-nm -u $m | awk '{print $2}' | tr '\n' ' ' >> $OUT
  echo >> $OUT
done
wc -l $OUT

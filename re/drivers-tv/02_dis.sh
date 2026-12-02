#!/bin/bash
# Full disassembly (with relocs) + strings + data relocs for each module
V=~/ota-work/vendorlibs/lib/modules
F=~/ota-work/fanmod/vb/x/lib/modules
D=<project>/re/drivers-tv/dis
mkdir -p $D
for m in $V/cpu_comm_dev.ko $V/mcu_comm_dev.ko $V/hidtvreg_dev.ko $V/bufmem_dev.ko $V/demux_dev.ko $V/ci_dev.ko $V/decd.ko $V/ge2d_dev.ko $V/tvutils.ko $V/vs_io_helper.ko $V/sunxi_dtmbip.ko $V/snd_alsa_trid.ko $V/dma-buf-test-exporter.ko $V/vf-test.ko $F/sunxi_tvtop.ko $F/sunxi-ve.ko $F/google-ve.ko $F/backlight.ko; do
  b=$(basename $m .ko)
  arm-linux-gnueabi-objdump -dr --no-show-raw-insn $m > $D/$b.dis
  strings -n 4 $m > $D/$b.str
  arm-linux-gnueabi-readelf -rW $m > $D/$b.rel
  arm-linux-gnueabi-readelf -sW $m > $D/$b.sym
done
ls -la $D | head -80

#!/bin/bash
export MTOOLS_SKIP_CHECK=1
I=<project>/backup/partitions/media_data.img
O=~/ota-work/vapps/oem; mkdir -p $O
mdir -/ -b -i $I :: 2>&1 | head -80
mcopy -n -i $I ::/shortcuts.config ::/customer.prop $O/ 2>&1
mcopy -n -s -i $I ::/etc $O/ 2>&1 | head
ls -la $O

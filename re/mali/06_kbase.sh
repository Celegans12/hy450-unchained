#!/bin/bash
K=~/ota-work/vendorlibs/lib/modules/mali_kbase.ko
O=<project>/re/mali
ls -la $K; file $K
arm-linux-gnueabi-nm $K | grep -iE " kbase_ioctl$| kbase_api_| kbase_mmap$| kbase_kinstr| hwcnt_reader| kbase_jit_init| kbase_api_handshake" | head -60
strings -a $K | grep -E "r[0-9]+p[0-9]-|vermagic|UK|version" | head
arm-linux-gnueabi-objdump -dr --no-show-raw-insn $K > $O/mali_kbase.dis

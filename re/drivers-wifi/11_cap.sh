#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
echo "== fdrv capable callers"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/aic8800_fdrv.ko | awk '/^[0-9a-f]+ <.*>:$/{fn=$2} /R_ARM_CALL\s+capable/{print fn; print prev2; print prev} {prev2=prev; prev=$0}'
echo "== rfkill capable callers"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/sunxi_rfkill.ko | awk '/^[0-9a-f]+ <.*>:$/{fn=$2} /R_ARM_CALL\s+capable/{print fn; print prev2; print prev} {prev2=prev; prev=$0}'
echo "== android_priv_cmd head"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/aic8800_fdrv.ko | awk '/<android_priv_cmd>:/,/^$/' | head -40

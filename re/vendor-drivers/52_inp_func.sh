#!/bin/bash
# print the strings behind __func__.N / other local statics: 52_inp_func.sh N [N...]
for n in "$@"; do
  a=$(grep -E "(__func__|ir_rx_dev_name|__FUNCTION__)\.$n$" /tmp/52_nm.txt | cut -d' ' -f1 | head -1)
  echo -n "$n "; python3 -I <project>/re/vendor-drivers/27_strs.py $a
done

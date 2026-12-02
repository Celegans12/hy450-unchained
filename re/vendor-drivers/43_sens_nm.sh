#!/bin/bash
# Show symbols in an address range of the stock vmlinux: 43_sens_nm.sh START END  (hex, no 0x)
V=~/ota-work/apctv/vmx/vmlinux
nm -n $V | awk -v s="$1" -v e="$2" '{a=strtonum("0x"$1)} a>=strtonum("0x"s) && a<strtonum("0x"e)'

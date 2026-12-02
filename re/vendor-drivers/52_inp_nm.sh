#!/bin/bash
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}nm -n $V > /tmp/52_nm.txt
awk -v lo="$1" -v hi="$2" 'BEGIN{lo=strtonum("0x" lo); hi=strtonum("0x" hi)} {a=strtonum("0x" $1); if(a>=lo && a<hi) print}' /tmp/52_nm.txt

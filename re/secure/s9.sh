#!/bin/bash
cd <project>/re/secure
D=~/ota-work/dt/sunxi.dts
for n in cir_param ir_param standby_param arisc_config s_uart_config "s_cir@" "box_start_os" "wakeup" "power_key" "bt_power"; do grep -n "$n" $D | head -5; done
for n in cir_param standby_param arisc_config box_start_os; do L=$(grep -n "^\s*$n\b\|\s$n {" $D | head -1 | cut -d: -f1); [ -n "$L" ] && sed -n "${L},$((L+45))p" $D; echo ----; done
L=$(grep -n "s_cir@" $D | head -1 | cut -d: -f1); sed -n "${L},$((L+40))p" $D

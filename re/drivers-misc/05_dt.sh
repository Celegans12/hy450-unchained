#!/bin/bash
D=~/ota-work/dt/sunxi.dts
O=<project>/re/drivers-misc
{
for n in hall ctp gsl stk3x1x lightsensor ls_para gsensor motor_para compass gy_para "s_cir\|ir@\|irrx\|cir" "standby\|wakeup\|ir_power\|power_key\|ir_addr\|ir_protocol\|supend\|super_standby" "keyboard\|gpadc\|lradc" "ce@\|crypto\|sunxi-ce\|sunxi-ss\|rng\|sid@\|efuse\|smc" "dramfreq\|dram\|devfreq\|mbus" "idle-states\|cpu-idle\|idle_state" "arisc\|scp\|cpus_config\|box_start\|cec"; do
 echo "############ $n"
 grep -n -i "$n" $D | head -60
done
} > $O/05_dt_grep.txt

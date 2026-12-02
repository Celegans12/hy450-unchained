#!/bin/bash
B=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost
D=$B/backend/gpu/mali_kbase_devfreq.c
echo "== all rockchip/opp_info/mdev refs in devfreq.c"; grep -nE 'rockchip|opp_info|mdev|monitor|system_monitor|ROCKCHIP' $D
echo "== same identifiers elsewhere in core (non-platform)"; grep -rnE 'opp_info|mdev_info|rockchip_' $B --include=*.[ch] | grep -vE '/platform/|devfreq.c' | sed "s#$B/##"
sed -n 40,60p $D; echo ...; sed -n 125,160p $D; echo ...; sed -n 620,645p $D
echo "== platform/rk files that call rockchip_*"; grep -lE 'rockchip_' $B/platform/rk/*.c

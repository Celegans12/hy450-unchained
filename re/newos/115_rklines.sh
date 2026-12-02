#!/bin/bash
B=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost
grep -rnE 'rockchip|ROCKCHIP|\brk_|pvtm|wake_lock|wakelock' $B --include=*.[ch] | grep -v '/platform/' | grep -v '/tests/' | sed "s#$B/##"
echo "== Kbuild/Makefile rockchip bits"; grep -nE 'rockchip|ROCKCHIP|rk|PLATFORM' $B/Kbuild | head; grep -nE 'PLATFORM_NAME' $B/Makefile | head -3
echo "== Kconfig default platform"; grep -nA4 'config MALI_PLATFORM_NAME' $B/Kconfig
echo "== src line"; grep -n '^src:=' $B/Kbuild

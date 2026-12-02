#!/bin/bash
# How much Rockchip-specific code sits in the g29p1 core (outside platform/)?
M=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost
echo "== files with rockchip/rk refs outside platform/"
grep -rlE 'rockchip|ROCKCHIP|rk_|pvtm|wakelock|wake_lock' $M --include=*.[ch] | grep -v '/platform/' | sed "s#$M/##"
echo "== include lines"; grep -rnE '#include <(soc/rockchip|linux/soc/rockchip|linux/wakelock)' $M --include=*.[ch] | grep -v /platform/ | sed "s#$M/##"
echo "== #ifdef CONFIG_ROCKCHIP-style guards outside platform/"; grep -rnE 'CONFIG_(ROCKCHIP|MALI_BIFROST_ROCKCHIP|ARCH_ROCKCHIP|NO_GKI)' $M --include=*.[ch] | grep -v /platform/ | wc -l
echo "== rk-specific symbols used in core"; grep -rhoE '\b(rockchip_[a-z_]+|rk_[a-z_]+|wake_lock[a-z_]*|pvtm_[a-z_]+)\(' $M --include=*.[ch] | grep -v '^$' | sort | uniq -c | sort -rn | head -20
echo "== total lines with rk refs outside platform/: $(grep -rnE 'rockchip|ROCKCHIP|\brk_|pvtm|wake_lock' $M --include=*.[ch] | grep -v /platform/ | wc -l)"

#!/bin/bash
M=~/build/h713/kbase-r47p0/work/drivers/gpu/arm/midgard
sed -n 285,302p $M/device/mali_kbase_device.c; echo ----
sed -n 360,385p $M/backend/gpu/mali_kbase_pm_metrics.c; echo ----
sed -n 3288,3300p $M/backend/gpu/mali_kbase_pm_driver.c; echo ----
grep -rn 'kbase_platform_dvfs_event' $M --include=*.h | head -3
K=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1)/include
grep -n 'hrtimer_setup_on_stack' $K/linux/hrtimer.h

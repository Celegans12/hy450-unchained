#!/bin/bash
M=~/build/h713/kbase-r47p0/work/drivers/gpu/arm/midgard
awk 'NR>=300 && NR<=360 && /^#/' $M/backend/gpu/mali_kbase_pm_metrics.c
grep -nE '^#' $M/backend/gpu/mali_kbase_pm_internal.h | awk -F: '$1>590 && $1<650'
grep -rnE 'MIDGARD_DVFS' $M/Kbuild $M/Makefile $M/backend/gpu/Kbuild | head
grep -c 'DCONFIG_MALI_MIDGARD_DVFS' ~/build/h713/kbase-r47p0/build.log
grep -o '\-DCONFIG_MALI_[A-Z_]*=[0-9]' ~/build/h713/kbase-r47p0/build.log | sort -u | head -20

/* SPDX-License-Identifier: GPL-2.0 */
/*
 * Stand-in for Rockchip's <soc/rockchip/rockchip_opp_select.h> so the Rockchip kbase g29p1 core builds on a
 * non-Rockchip SoC (Allwinner H713, mainline Linux). Only what the kbase core uses: the per-device OPP info with
 * two state flags and the DVFS lock around frequency changes.
 */
#ifndef __HY450_STUB_ROCKCHIP_OPP_SELECT_H
#define __HY450_STUB_ROCKCHIP_OPP_SELECT_H

#include <linux/mutex.h>
#include <linux/types.h>

struct rockchip_opp_info {
	bool is_rate_volt_checked;
	bool is_runtime_active;
	struct mutex dvfs_lock;		/* serialises rate changes, as Rockchip's helper does */
	bool dvfs_lock_ready;
};

static inline void rockchip_opp_dvfs_lock(struct rockchip_opp_info *info)
{
	if (!info->dvfs_lock_ready) {
		mutex_init(&info->dvfs_lock);
		info->dvfs_lock_ready = true;
	}
	mutex_lock(&info->dvfs_lock);
}

static inline void rockchip_opp_dvfs_unlock(struct rockchip_opp_info *info)
{
	mutex_unlock(&info->dvfs_lock);
}

#endif

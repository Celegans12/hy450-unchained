/* SPDX-License-Identifier: GPL-2.0 */
/*
 * Stand-in for Rockchip's system monitor (temperature-based OPP adjustment), which does not exist on the H713.
 * Registration reports -ENODEV; kbase's devfreq code already treats that as "without system monitor".
 */
#ifndef __HY450_STUB_ROCKCHIP_SYSTEM_MONITOR_H
#define __HY450_STUB_ROCKCHIP_SYSTEM_MONITOR_H

#include <linux/device.h>
#include <linux/err.h>
#include <soc/rockchip/rockchip_opp_select.h>

enum monitor_dev_type { MONITOR_TYPE_CPU = 0, MONITOR_TYPE_DEV };

struct monitor_dev_info;

struct monitor_dev_profile {
	enum monitor_dev_type type;
	void *data;
	struct rockchip_opp_info *opp_info;
	int (*low_temp_adjust)(struct monitor_dev_info *info, bool is_low);
	int (*high_temp_adjust)(struct monitor_dev_info *info, bool is_high);
	int (*check_rate_volt)(struct monitor_dev_info *info);
};

static inline int rockchip_monitor_dev_low_temp_adjust(struct monitor_dev_info *info, bool is_low)
{
	return 0;
}

static inline int rockchip_monitor_dev_high_temp_adjust(struct monitor_dev_info *info, bool is_high)
{
	return 0;
}

static inline int rockchip_monitor_check_rate_volt(struct monitor_dev_info *info)
{
	return 0;
}

static inline struct monitor_dev_info *
rockchip_system_monitor_register(struct device *dev, struct monitor_dev_profile *devp)
{
	return ERR_PTR(-ENODEV);
}

static inline void rockchip_system_monitor_unregister(struct monitor_dev_info *info)
{
}

#endif

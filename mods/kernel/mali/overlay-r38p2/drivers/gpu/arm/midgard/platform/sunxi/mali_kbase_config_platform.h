/* SPDX-License-Identifier: GPL-2.0 */
/* HY450 / H713 platform configuration for Mali kbase. */
#define POWER_MANAGEMENT_CALLBACKS (&sunxi_pm_callbacks)
#define PLATFORM_FUNCS (&sunxi_platform_funcs)
#define CLK_RATE_TRACE_OPS (NULL)
#define POWER_MODEL_CALLBACKS (NULL)
#define AUTO_SUSPEND_DELAY (100)

extern struct kbase_pm_callback_conf sunxi_pm_callbacks;
extern struct kbase_platform_funcs_conf sunxi_platform_funcs;

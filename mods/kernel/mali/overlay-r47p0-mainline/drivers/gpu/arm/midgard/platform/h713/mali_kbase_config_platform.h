/* SPDX-License-Identifier: GPL-2.0 WITH Linux-syscall-note */
/*
 * Platform "h713": Arm's generic devicetree platform (power management through clocks, regulators and runtime PM
 * from the device tree) plus H713 init that releases the GPU reset line(s) named in the DT node.
 */
#define POWER_MANAGEMENT_CALLBACKS (&pm_callbacks)

#define PLATFORM_FUNCS (&h713_platform_funcs)

#define CLK_RATE_TRACE_OPS (&clk_rate_trace_ops)

extern struct kbase_pm_callback_conf pm_callbacks;
extern struct kbase_clk_rate_trace_op_conf clk_rate_trace_ops;
extern struct kbase_platform_funcs_conf h713_platform_funcs;

/* Autosuspend delay (ms) for runtime PM; same as Arm's devicetree platform and our r38p2 measurements. */
#define AUTO_SUSPEND_DELAY (100)

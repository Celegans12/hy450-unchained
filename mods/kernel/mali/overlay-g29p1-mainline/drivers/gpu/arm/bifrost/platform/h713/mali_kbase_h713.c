// SPDX-License-Identifier: GPL-2.0
/*
 * H713 (sun50iw12) platform bits for Arm kbase g29p1 (Rockchip tree) on mainline Linux.
 *
 * - Releases the GPU reset line(s) from the DT node ("resets", as Panfrost uses them) at probe and asserts them
 *   again at removal.
 * - Takes the "bus" clock out of kbase's clock list and keeps it on. kbase enables every DT clock at probe
 *   (power_control_init, which runs before this hook) and gates/scales the ones in its list; the H713 node lists
 *   "core" and "bus" (Panfrost style) and only "core" should follow the GPU OPP. (This tree's devfreq changes rates
 *   through dev_pm_opp_set_rate(), which drives the first clock only, but runtime PM and the clock-rate trace still
 *   walk the whole list.)
 * - Regulator and the GPU power domain are handled by Arm's generic devicetree code and runtime PM.
 */
#include <linux/clk.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/reset.h>
#include <mali_kbase.h>
#include <mali_kbase_config.h>

static struct reset_control *h713_gpu_rst;
static struct clk *h713_bus_clk;

static void h713_take_bus_clock(struct kbase_device *kbdev)
{
	int idx = of_property_match_string(kbdev->dev->of_node, "clock-names", "bus");
	unsigned int i;

	if (idx < 0 || (unsigned int)idx >= kbdev->nr_clocks || !kbdev->clocks[idx])
		return;
	h713_bus_clk = kbdev->clocks[idx];
	for (i = (unsigned int)idx; i + 1 < kbdev->nr_clocks; i++)
		kbdev->clocks[i] = kbdev->clocks[i + 1];
	kbdev->clocks[--kbdev->nr_clocks] = NULL;
	dev_info(kbdev->dev, "h713: bus clock kept on outside DVFS (%lu Hz), %u clock(s) left to kbase\n",
		 clk_get_rate(h713_bus_clk), kbdev->nr_clocks);
}

static int h713_platform_init(struct kbase_device *kbdev)
{
	int err;

	h713_gpu_rst = devm_reset_control_array_get_optional_shared(kbdev->dev);
	if (IS_ERR(h713_gpu_rst))
		return dev_err_probe(kbdev->dev, PTR_ERR(h713_gpu_rst), "GPU reset lines\n");
	err = reset_control_deassert(h713_gpu_rst);
	if (err) {
		dev_err(kbdev->dev, "GPU reset deassert failed: %d\n", err);
		return err;
	}
	h713_take_bus_clock(kbdev);
	/* Rockchip's devfreq code takes kbdev->opp_info's DVFS lock (stand-in header): set it up before devfreq runs */
	mutex_init(&kbdev->opp_info.dvfs_lock);
	kbdev->opp_info.dvfs_lock_ready = true;
	return 0;
}

static void h713_platform_term(struct kbase_device *kbdev)
{
	if (h713_bus_clk) {
		/* kbase enabled it in power_control_init; we own it since h713_take_bus_clock() */
		clk_disable_unprepare(h713_bus_clk);
		clk_put(h713_bus_clk);
		h713_bus_clk = NULL;
	}
	if (!IS_ERR_OR_NULL(h713_gpu_rst))
		reset_control_assert(h713_gpu_rst);
}

struct kbase_platform_funcs_conf h713_platform_funcs = {
	.platform_init_func = h713_platform_init,
	.platform_term_func = h713_platform_term,
};

MODULE_DESCRIPTION("Arm Mali Bifrost kbase g29p1 for Allwinner H713 (mainline)");

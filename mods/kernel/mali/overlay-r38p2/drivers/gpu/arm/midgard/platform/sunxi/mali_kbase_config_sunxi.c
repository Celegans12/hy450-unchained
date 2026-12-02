// SPDX-License-Identifier: GPL-2.0
/*
 * Allwinner H713 (sun50iw12p1, HY450) platform glue for Mali-G31 kbase.
 *
 * Re-implemented from the behaviour of the vendor r20p0 module
 * (sunxi_platform_init / sunxi_pm_callback_power_on/off, see
 * re/mali-kernel/03_glue_annot.txt):
 *   - DT clocks: 0 = clk_parent (GPU PLL), 1 = clk_mali, 2 = clk_bus
 *   - rate set on parent and mali, bus clock enabled, reset deasserted,
 *     then clk_set_parent(mali, parent)
 *   - fixed frequency (dvfs_status = 0 on this board), fixed 0.96 V vdd-sys:
 *     the regulator is never driven (independent_power = 0)
 *   - power on/off through runtime PM (genpd pd_gpu), 100 ms autosuspend;
 *     clocks stay enabled
 * Left out on purpose: protected-mode register (no L1 DRM on this unit),
 * the vendor debugfs frequency writer (not OPP-validated) and scenectrl.
 */
#include <linux/clk.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/pm_opp.h>
#include <linux/pm_runtime.h>
#include <linux/reset.h>
#include <mali_kbase.h>
#include <mali_kbase_defs.h>
#include <mali_kbase_config.h>
#include "mali_kbase_config_platform.h"

/* 700 MHz = what the stock driver runs on this unit (bin 0x000a0040, OPPs 174/232/348/700 at
 * 0.96 V; 600 is not a valid OPP for this bin). Measured 2026-12-02. */
static unsigned int gpu_mhz = 700;
module_param(gpu_mhz, uint, 0444);
MODULE_PARM_DESC(gpu_mhz, "fixed GPU clock in MHz (default 700 as stock on HY450; must be an OPP of the DT table)");

struct sunxi_gpu {
	struct clk *bus_clk;
	struct reset_control *reset;
	bool powered;
	bool lost;	/* power domain may have been cut (system suspend) */
	unsigned long freq;
};
static struct sunxi_gpu *sg;

static int sunxi_platform_init(struct kbase_device *kbdev)
{
	struct device *dev = kbdev->dev;
	struct clk *parent = kbdev->clocks[0], *mali = kbdev->clocks[1];
	unsigned long want = (unsigned long)gpu_mhz * 1000000UL, f = want;
	struct dev_pm_opp *opp;
	u32 v = 0;
	int err;

	if (!parent || !mali) {
		dev_err(dev, "sunxi gpu: clk_parent/clk_mali missing\n");
		return -ENODEV;
	}
	sg = devm_kzalloc(dev, sizeof(*sg), GFP_KERNEL);
	if (!sg)
		return -ENOMEM;

	if (!of_property_read_u32(dev->of_node, "dvfs_status", &v) && v)
		dev_info(dev, "sunxi gpu: DT asks for dvfs; this build runs a fixed clock\n");

	/* Only a frequency the DT OPP table lists. The table is not filtered by chip bin and the
	 * voltage is a fixed 0.96 V, so anything above 600 MHz also needs the table to say so;
	 * without a table, never go above 600. */
	opp = dev_pm_opp_find_freq_exact(dev, want, true);
	if (IS_ERR(opp)) {
		if (want != 600000000UL)
			dev_err(dev, "sunxi gpu: %u MHz not in the OPP table (%ld), using 600\n",
				gpu_mhz, PTR_ERR(opp));
		f = 600000000UL;
	} else {
		dev_pm_opp_put(opp);
	}
	sg->freq = f;

	/* same order as the vendor glue (rate, reset, bus clock, then reparent) */
	err = clk_set_rate(parent, f);
	if (!err)
		err = clk_set_rate(mali, f);
	if (err)
		dev_err(dev, "sunxi gpu: set rate %lu failed (%d)\n", f, err);

	sg->reset = devm_reset_control_get(dev, NULL);
	if (IS_ERR(sg->reset)) {
		err = PTR_ERR(sg->reset);
		dev_err(dev, "sunxi gpu: no reset control (%d)\n", err);
		sg->reset = NULL;
		return err;	/* GPU would stay in reset: never touch its registers */
	}

	sg->bus_clk = of_clk_get(dev->of_node, 2);
	if (IS_ERR(sg->bus_clk)) {
		err = PTR_ERR(sg->bus_clk);
		dev_err(dev, "sunxi gpu: no bus clock (%d)\n", err);
		sg->bus_clk = NULL;
		return err;
	}
	err = clk_prepare_enable(sg->bus_clk);
	if (err) {
		dev_err(dev, "sunxi gpu: bus clock enable failed (%d)\n", err);
		clk_put(sg->bus_clk);
		sg->bus_clk = NULL;
		return err;
	}

	pm_runtime_set_autosuspend_delay(dev, AUTO_SUSPEND_DELAY);
	pm_runtime_use_autosuspend(dev);
	pm_runtime_enable(dev);

	if (sg->reset)
		reset_control_deassert(sg->reset);

	err = clk_set_parent(mali, parent);
	if (err)
		dev_err(dev, "sunxi gpu: set parent failed (%d)\n", err);

	dev_info(dev, "sunxi gpu: %lu MHz (mali %lu Hz), fixed clock, hy450 r38p2 glue\n",
		 f / 1000000, clk_get_rate(mali));
	return 0;
}

static void sunxi_platform_term(struct kbase_device *kbdev)
{
	struct device *dev = kbdev->dev;

	pm_runtime_disable(dev);
	if (sg && sg->bus_clk) {
		clk_disable_unprepare(sg->bus_clk);
		clk_put(sg->bus_clk);
	}
	/* the vendor glue deasserts here as well (leaves the block out of reset) */
	if (sg && sg->reset)
		reset_control_deassert(sg->reset);
	sg = NULL;
}

/* returns 1 when GPU state may have been lost, 0 otherwise (as the stock glue) */
static int sunxi_pm_power_on(struct kbase_device *kbdev)
{
	int ret;

	if (sg->powered)
		return 1;
	sg->powered = true;
	ret = pm_runtime_get_sync(kbdev->dev);
	if (ret < 0) {
		/* r38p2 cannot recover from this; drop the usage count so runtime PM is not
		 * stuck, and ask for a full re-init in case power comes back. */
		pm_runtime_put_noidle(kbdev->dev);
		WARN(1, "sunxi gpu runtime_get_sync err %d\n", ret);
		return 1;
	}
	if (ret == 1 && !sg->lost)
		return 0;	/* was still active: registers kept */
	sg->lost = false;
	return 1;
}

/* System suspend: genpd cuts pd_gpu even though runtime PM may still say "active",
 * so force a full GPU re-init on the next power-on (the vendor glue missed this). */
static void sunxi_pm_suspend(struct kbase_device *kbdev)
{
	sg->lost = true;
	if (sg->powered) {
		sg->powered = false;
		pm_runtime_put_sync_suspend(kbdev->dev);
	}
}

static void sunxi_pm_power_off(struct kbase_device *kbdev)
{
	if (!sg->powered)
		return;
	sg->powered = false;
	pm_runtime_mark_last_busy(kbdev->dev);
	pm_runtime_put_autosuspend(kbdev->dev);
}

struct kbase_pm_callback_conf sunxi_pm_callbacks = {
	.power_on_callback = sunxi_pm_power_on,
	.power_off_callback = sunxi_pm_power_off,
	.power_suspend_callback = sunxi_pm_suspend,
	.power_resume_callback = NULL,
};

struct kbase_platform_funcs_conf sunxi_platform_funcs = {
	.platform_init_func = sunxi_platform_init,
	.platform_term_func = sunxi_platform_term,
};

int kbase_platform_early_init(void)
{
	return 0;
}

static struct kbase_platform_config sunxi_platform_config;

struct kbase_platform_config *kbase_get_platform_config(void)
{
	return &sunxi_platform_config;
}

/* The Nest r38p2 tree carries two Amlogic fault counters in the core
 * (mali_kbase.h "meson graphics"); they are plain statistics. */
int meson_gpu_data_invalid_count;
int meson_gpu_fault;

#!/usr/bin/env python3
# One-off: replace struct sunxi_codec_info in the reconstructed sun50iw12-codec.h by the vendor layout (DWARF).
import sys
p = sys.argv[1]
t = open(p).read()
i = t.index('struct sunxi_codec_info {')
j = t.index('};', i) + 2
new = '''/*
 * H713 vendor layout (DWARF, 96 bytes). Public: no plltvfe, lineout_vol/hpout_vol instead of
 * speaker_vol/headphone_vol, a vol_supply regulator pair and an i2s_params block; no
 * adc_data_dest/spk_status/hp_status/dac_swap_en/adc_swap_en.
 */
struct sunxi_codec_info {
	struct device *dev;				/* 0x00 */
	/* module reg resource about */
	void __iomem *codec_addr;			/* 0x04 */
	void __iomem *i2s_addr;				/* 0x08 */
	struct regmap *codec_regmap;			/* 0x0c */
	struct regmap *i2s_regmap;			/* 0x10 */

	/* module clk about */
	struct clk *pllclk;				/* 0x14 */
	struct clk *plltvfe;				/* 0x18 H713 vendor */
	struct clk *dacclk;				/* 0x1c */
	struct clk *adcclk;				/* 0x20 */
	struct clk *codec_clk_bus;			/* 0x24 */
	struct reset_control *codec_clk_rst;		/* 0x28 */

	/* module private data about */
	u32 digital_vol;				/* 0x2c */
	u32 speaker_vol;				/* 0x30 */
	u32 headphone_vol;				/* 0x34 */

	/* module speaker output about */
	struct codec_spk_config spk_cfg;		/* 0x38 */

	/* module hardware algo about (parsed, never used) */
	struct codec_hw_algo_config algo_cfg;		/* 0x44 */

	/* codec output data src select */
	int dac_data_src; /* 0 -> APB; 1 -> I2S */	/* 0x48 */
	int adc_data_dest; /* 0 -> APB; 1 -> I2S */	/* 0x4c */
	int spk_status;					/* 0x50 */
	int hp_status;					/* 0x54 */
	int dac_swap_en;				/* 0x58 */
	int adc_swap_en;				/* 0x5c */
};'''
t = t[:i] + new + t[j:]
t = t.replace('#ifndef _SUN50IW12_CODEC_H', '''/*
 * RECONSTRUCTED SOURCE (2026-12-02): vendor header as needed by the reconstructed
 * sun50iw12-codec.c; base: sound/soc/sunxi/sun50iw12-codec.h, GammaKinematics/sunxi_kernel abfe049.
 * Only struct sunxi_codec_info is changed (vendor layout from DWARF); register defines unchanged
 * (the ones the vendor .c uses agree with the binary).
 */
#ifndef _SUN50IW12_CODEC_H''', 1)
open(p, 'w').write(t)
print('ok')

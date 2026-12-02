#!/usr/bin/env python3
# One-off: replace the public "new phy" block (SUN8IW20/SUN20IW1 only) of sunxi-hci.c with the
# vendor's usb_phyx_res_auto_cal(). usage: 51_aud_hci_edit.py <file>
import sys
p = sys.argv[1]
L = open(p).read().split('\n')
s = L.index('#if defined(CONFIG_ARCH_SUN8IW20) || defined(CONFIG_ARCH_SUN20IW1)')
assert L[s + 1] == '/*for new phy*/'
e = s + 1
while not L[e].startswith('#if defined(CONFIG_ARCH_SUN8IW7) || defined(CONFIG_ARCH_SUN8IW12)'):
    e += 1
new = r'''/* line 326 */
/*
 * H713 vendor: replaces the public "new phy" helpers (usb_new_phyx_*, usb_new_phy_init: SUN8IW20 /
 * SUN20IW1 only, not in the vendor file). One-shot USB PHY resistor calibration through the
 * RESCAL control register in SYS_CFG (0x03000160), done once per port on the first open_clock().
 * Register bits as written by the binary: bit0 RESCAL enable, bit1 calibration start (pulse
 * ~10 us), bit2 cleared, bit(4+usbc_no) cleared (per-port "use fixed value" select).
 */
#define SUNXI_SYS_CFG_RESCAL_CTRL	0x03000160

static void usb_phyx_res_auto_cal(__u32 usbc_no)
{
	void __iomem *rescal;
	u32 reg_value;

	/* VENDOR BUG: usbc_no is not range-checked against rescal_flag[4] (callers pass 0..3). */
	if (rescal_flag[usbc_no])
		return;

	/* VENDOR BUG: ioremap() result is not checked. */
	rescal = ioremap(SUNXI_SYS_CFG_RESCAL_CTRL, 4);

	reg_value = USBC_Readl(rescal);
	reg_value &= ~(0x1 << 0);
	USBC_Writel(reg_value, rescal);

	reg_value = USBC_Readl(rescal);
	reg_value &= ~(0x10 << usbc_no);
	USBC_Writel(reg_value, rescal);

	reg_value = USBC_Readl(rescal);
	reg_value &= ~(0x1 << 2);
	USBC_Writel(reg_value, rescal);

	reg_value = USBC_Readl(rescal);
	reg_value |= (0x1 << 0) | (0x1 << 1);
	USBC_Writel(reg_value, rescal);

	udelay(10);

	reg_value = USBC_Readl(rescal);
	reg_value &= ~(0x1 << 1);
	USBC_Writel(reg_value, rescal);

	rescal_flag[usbc_no] = 1;

	iounmap(rescal);
}
'''.split('\n')
L[s:e] = new
open(p, 'w').write('\n'.join(L))
print('replaced lines', s + 1, '..', e)

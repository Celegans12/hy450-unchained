#!/usr/bin/env python3
# One-off: apply the remaining vendor differences to the reconstructed sunxi-hci.c (exact-text replaces).
import sys
p = sys.argv[1]
t = open(p).read()

def rep(old, new, count=1):
    global t
    n = t.count(old)
    assert n == count, (n, old[:80])
    t = t.replace(old, new)

# globals: vendor rescal_flag (DWARF line 74)
rep('static struct sunxi_hci_hcd sunxi_xhci;\n',
    'static struct sunxi_hci_hcd sunxi_xhci;\n\n'
    '/* H713 vendor: per-port "PHY resistor calibration done" flags (line 74) */\n'
    'static __u8 rescal_flag[4];\n')

# open_clock / close_clock delays: udelay(20) in the binary (__const_udelay(0x51eb7c), HZ=250)
rep('\t\tudelay(10);\n', '\t\tudelay(20); /* H713 vendor: public udelay(10) */\n', 3)
rep('''#if defined(CONFIG_ARCH_SUN8IW20) || defined(CONFIG_ARCH_SUN20IW1)
	usb_new_phy_init(sunxi_hci);
#endif
''', '''	/* H713 vendor: no usb_new_phy_init() (removed with the new-phy helpers) */
''')
rep('''		if (sunxi_hci->reset_phy)
			reset_control_deassert(sunxi_hci->reset_phy);
''', '''		/* H713 vendor: assert (public deasserts here, a public bug) */
		if (sunxi_hci->reset_phy)
			reset_control_assert(sunxi_hci->reset_phy);
''')
rep('static int close_clock(struct sunxi_hci_hcd *sunxi_hci, u32 ohci)\n',
    '/* line 752 */\nstatic int close_clock(struct sunxi_hci_hcd *sunxi_hci, u32 ohci)\n')

# __usb_passby: non-HSIC branch (verified in the disassembly at 0xc066af20)
rep('''		} else {
			/* AHB Master interface INCR8 enable */
			reg_value |= (1 << 10);
			/* AHB Master interface burst type INCR4 enable */
			reg_value |= (1 << 9);
			/* AHB Master interface INCRX align enable */
			reg_value |= (1 << 8);
			if (sunxi_hci->usbc_no == HCI0_USBC_NO)
#ifdef SUNXI_USB_FPGA
				/* enable ULPI, disable UTMI */
				reg_value |= (0 << 0);
#else
				/* enable UTMI, disable ULPI */
				reg_value |= (1 << 0);
#endif
			else
				/* ULPI bypass enable */
				reg_value |= (1 << 0);
		}''', '''		} else {
			/*
			 * H713 vendor: the AHB master INCR8/INCR4/INCRX bits (10:8) are NOT set on
			 * enable; only bit 0 (UTMI/ULPI bypass) is.
			 */
			reg_value |= (1 << 0);
		}''')
rep('''			/* AHB Master interface INCR8 disable */
			reg_value &= ~(1 << 10);
			/* AHB Master interface burst type INCR4 disable */
			reg_value &= ~(1 << 9);
			/* AHB Master interface INCRX align disable */
			reg_value &= ~(1 << 8);
			/* ULPI bypass disable */
			reg_value &= ~(1 << 0);''', '''			/* H713 vendor: clears bits 11:8 (public: 10:8) and the bypass bit */
			reg_value &= ~(0xf << 8);
			/* ULPI bypass disable */
			reg_value &= ~(1 << 0);''')

# drvvbus-en GPIO support does not exist in the vendor file (nor in its struct sunxi_hci_hcd)
rep('''	if (sunxi_hci->drvvbus_en_gpio_valid) {
		ret = gpio_request(sunxi_hci->drvvbus_en_gpio_set.gpio, NULL);
		if (ret != 0) {
			DMSG_PANIC("request %s gpio:%d\\n", sunxi_hci->hci_name,
				   sunxi_hci->drvvbus_en_gpio_set.gpio);
		} else {
			gpio_direction_output(sunxi_hci->drvvbus_en_gpio_set.gpio, 0);
		}
	}

''', '''	/* H713 vendor: no drvvbus-en GPIO */

''')
rep('''	if (sunxi_hci->drvvbus_en_gpio_valid) {
		gpio_free(sunxi_hci->drvvbus_en_gpio_set.gpio);
		sunxi_hci->drvvbus_en_gpio_valid = 0;
	}

''', '''	/* H713 vendor: no drvvbus-en GPIO */

''')
rep('''
	if (sunxi_hci->drvvbus_en_type == USB_DRVVBUS_EN_TYPE_GPIO) {
		if (sunxi_hci->drvvbus_en_gpio_valid)
			__gpio_set_value(sunxi_hci->drvvbus_en_gpio_set.gpio,
					 is_on);
	}
''', '''
	/* H713 vendor: no drvvbus-en GPIO */
''', 2)
i = t.index('\t/* usbc drvvbus-en */')
j = t.index('\t/* wakeup-source */')
t = t[:i] + '\t/* H713 vendor: no "drvvbus-en" property / GPIO */\n\n' + t[j:]

# wakeup source: vendor only checks wakeup_source_flag
rep('''	if (sunxi_hci->wakeup_source_flag && sunxi_hci->wakeup_suspend) {''',
    '''	/* H713 vendor: wakeup_suspend is not checked (public: flag && wakeup_suspend) */
	if (sunxi_hci->wakeup_source_flag) {''')

# vendor decl lines on the remaining out-of-line functions
for sig, ln in [('static void __usb_passby(', 817), ('static void usb_passby(', 890),
                ('void sunxi_set_host_hisc_rdy(', 1011), ('void sunxi_set_host_vbus(', 1020),
                ('static void __sunxi_set_vbus(', 1040), ('static void sunxi_set_vbus(', 1086),
                ('int sunxi_get_hci_num(', 1427), ('void enter_usb_standby(', 1470),
                ('void exit_usb_standby(', 1514), ('static int sunxi_hci_dump_reg_all(', 1593),
                ('static int sunxi_hci_dump_reg(', 1735), ('int sunxi_hci_standby_completion(', 1884),
                ('int exit_sunxi_hci(', 1934), ('int init_sunxi_hci(', 1944),
                ('static int __parse_hci_str(', 2025), ('static int __init init_sunxi_hci_class(', 2156),
                ('void __iomem *usb_phy_csr_read(', 117), ('void __iomem *usb_phy_csr_write(', 141),
                ('int usb_phyx_tp_write(', 165), ('int usb_phyx_write(', 225),
                ('int usb_phyx_read(', 253), ('int usb_phyx_tp_read(', 279)]:
    rep('\n' + sig, '\n/* line %d */\n' % ln + sig)
open(p, 'w').write(t)
print('ok')

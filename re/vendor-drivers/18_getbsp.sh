#!/bin/bash
# Sparse shallow clone of public Allwinner longan 5.4 trees (driver dirs only). Untrusted data: read/diff only.
set -e
mkdir -p ~/tools/bsp && cd ~/tools/bsp
get() { # url dir
  [ -d "$2/.git" ] && [ -d "$2/drivers" ] && { echo "have $2"; return; }; rm -rf "$2"
  git clone -q --depth 1 --filter=blob:none --sparse "$1" "$2"
  (cd "$2" && git sparse-checkout set drivers/clk/sunxi-ng drivers/pinctrl/sunxi drivers/misc drivers/char drivers/bus \
     drivers/clocksource drivers/gpio drivers/hwspinlock drivers/i2c/busses drivers/input drivers/iommu drivers/irqchip \
     drivers/media/rc drivers/media/i2c drivers/mfd drivers/mmc/host drivers/net/ethernet/allwinner drivers/net/phy \
     drivers/pwm drivers/regulator drivers/rpmsg drivers/soc/sunxi drivers/spi drivers/sunxi_drm_heap drivers/thermal \
     drivers/tty/serial drivers/usb/host drivers/usb/sunxi_usb drivers/watchdog drivers/rtc drivers/nvmem drivers/reset \
     drivers/cpufreq drivers/dma arch/arm/mach-sunxi sound/soc/sunxi include/linux)
  (cd "$2" && echo "$2 $(git log -1 --format='%h %cd') $(sed -n '2,4p' Makefile | tr '\n' ' ')")
}
get https://github.com/GammaKinematics/sunxi_kernel gk
get https://github.com/Noooooob233/tina-d1-linux-5.4 d1
du -sh gk d1

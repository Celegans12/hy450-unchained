cd ~/ota-work/fanmod/vb/x/lib/modules/
for m in backlight.ko sunxi_tvtop.ko; do echo "=== $m"; arm-linux-gnueabi-nm $m | grep -E " [tTdD] " | grep -vE "__UNIQUE|_note|__this" | head -50; strings -n 5 $m | grep -vE "^\.|^__|^\$" | grep -iE "pwm|duty|bright|current|lamp|led|eco|temp|level|attr|/dev|sys|mode|%" | head -40; done
cd ~/ota-work/kre
echo "=== IR"; grep -iE "multi_ir|sunxi_ir|ir_uinput|s_cir|irrcv|ir_key" nm.txt | grep -iE " [tT] " | head -30
echo "=== cpu_comm/mcu_comm ko fops"; for m in cpu_comm_dev.ko mcu_comm_dev.ko ci_dev.ko bufmem_dev.ko demux_dev.ko vs_io_helper.ko; do echo "-- $m"; arm-linux-gnueabi-nm vmods/$m | grep -iE "ioctl|mmap|remap_pfn|ioremap|_open$"; done

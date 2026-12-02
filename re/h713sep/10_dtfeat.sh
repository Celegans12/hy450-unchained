#!/bin/bash
# Which board-feature drivers does each kernel carry vs what our DT uses.
W=~/fwdl/h713_20250922_gd/work
for d in jul ex; do echo "== DT $d"; grep -n -iE "icm|status.led|spi_sensor|temp_poweroff|temp_warn|dozing|prj_mode|ntc|dc_motor|bl_array|wlan|sdc_type|lsm6|compatible = \"allwinner,sunxi-fan|fan" $W/$d/sunxi.dts | head -40; done
for d in jul ex; do echo "== kernel $d driver compat strings"; strings -n 5 $W/$d/kernel | grep -iE '^(icm4260x|lsm6dsr|lsm6dsv|allwinner,.*fan.*|.*motor.*|hy,.*|sunxi,.*prj.*|.*status-led.*|ntc.*)$' | sort -u | head -20; done

#!/bin/bash
# Kernel built-in feature strings our board relies on; SCP version; dangling license scripts; boot0 byte 0xf5.
W=~/fwdl/h713_20250922_gd/work; T=$W/tree
for k in stk8ba prj343x icm4260x lsm6dsv lsm6dsr temp_poweroff temp_warn status-led-gpio spi_sensor dozing_duty dc_motor ntc_read speedlevel fg-warn-speed "Backlight: Timeout"; do printf '%-20s jul=%-4s sep=%s\n' "$k" $(strings $W/jul/kernel | grep -c -- "$k") $(strings $W/ex/kernel | grep -c -- "$k"); done
echo "== scp version"; for d in jul ex; do strings -n 4 $W/$d/bp/scp | grep -E 'v[0-9]+\.[0-9]+(-[0-9]+)?|20[12][0-9]' | head -3 | tr '\n' '|'; echo; done
echo "== license/oem scripts present in sep?"; ls -la $T/system_a/system/bin/ | grep -E 'license|cp_oem|remove_oem|change_bootlogo|hdcp' 
echo "== boot0 bytes 0xe0..0x100"; for d in jul ex; do xxd -s 0xe0 -l 0x20 $W/$d/boot0_sdcard.fex; done
echo "== bres display_cfg.xml diff"; diff $W/jul/bres/mips/display_cfg.xml $W/ex/bres/mips/display_cfg.xml
echo "== tpjz 4.7 vs 5.8 (focus) native libs"; ls -la $T/product_a/app/tpjz_allwinner/lib/arm/

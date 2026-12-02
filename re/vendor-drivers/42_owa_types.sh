#!/bin/bash
# Dump OWA struct layouts and data from stock vmlinux DWARF.
V=~/ota-work/apctv/vmx/vmlinux
gdb -q -batch -nx -ex 'set width 0' -ex 'set print type hex on' \
 -ex 'ptype /o struct sunxi_owa_info' -ex 'ptype /o struct sunxi_owa_pinctl_info' -ex 'ptype /o struct sunxi_owa_clk_info' \
 -ex 'ptype /o struct sunxi_owa_mem_info' -ex 'ptype /o struct sunxi_owa_rx_info' -ex 'ptype /o struct sunxi_owa_dts_info' \
 -ex 'ptype struct gpio_config' -ex 'ptype /o struct sunxi_dma_params' \
 -ex 'print sunxi_owa_dai' -ex 'print sunxi_owa_dai_ops' -ex 'print sunxi_owa_component' -ex 'print sunxi_owa_regmap_config' \
 -ex 'print sunxi_owa_controls' -ex 'print sunxi_owa_of_match' -ex 'print sunxi_owa_driver' \
 -ex 'print dev_attr_owa_rx_bits' -ex 'print dev_attr_owa_rx_freq' -ex 'print sample_rate_orig' -ex 'print sample_rate_freq' \
 -ex 'print owa_format_function' -ex 'print owa_rx_data_type' -ex 'print owa_hub_function' -ex 'print owa_format_enum' \
 -ex 'print __UNIQUE_ID_author76' -ex 'print __UNIQUE_ID_description77' -ex 'print __UNIQUE_ID_license78' -ex 'print __UNIQUE_ID_alias79' \
 $V 2>&1
grep -n 'owa\|spdif' ~/ota-work/dt/sunxi.dts | head -40
grep -rn 'OWA\|SPDIF' ~/ota-work/apctv/vmx/config* 2>/dev/null | head; ls ~/ota-work/apctv/vmx/

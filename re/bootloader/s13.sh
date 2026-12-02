cd ~/ota-work/dt
grep -n -E "burn_secure|target|box_start|irkey|power_mode|debug_mode|storage_type|card_boot|secure" pkg_dtb1.dts | head -30

cd ~/ota-work/dt
for f in pkg_dtb1.dts sunxi.dts; do echo "#### $f"; grep -n -E "reboot|_key \{|key_max|key_min|key_detect|ir_boot_recovery|ir_recovery|uart0 \{|uart@2500000|serial@2500000|bootargs|stdout|console|fastboot|efex|secure|burn_key|android_trust|verify|status = \"(okay|disabled)\";.*uart" $f | head -60; done

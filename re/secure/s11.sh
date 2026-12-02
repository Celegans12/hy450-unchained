#!/bin/bash
cd ~/ota-work/dt
for f in sunxi.dts pkg_dtb0.dts pkg_dtb1.dts; do echo $f $(grep -c ir_power_key_code $f) $(md5sum < $f | cut -c1-8); done
diff <(sed -n '/cir_param {/,/};/p' sunxi.dts) <(sed -n '/cir_param {/,/};/p' pkg_dtb1.dts) && echo same_cir_kernel_vs_pkg1
diff <(sed -n '/cir_param {/,/};/p' pkg_dtb0.dts) <(sed -n '/cir_param {/,/};/p' pkg_dtb1.dts) && echo same_cir_pkg0_vs_pkg1
diff <(sed -n '/standby_param {/,/};/p' pkg_dtb0.dts) <(sed -n '/standby_param {/,/};/p' pkg_dtb1.dts) && echo same_standby
grep -n 'super_standby\|standby_mode\|fake_power\|box_start\|start_type\|power_mode' sunxi.dts pkg_dtb1.dts | head

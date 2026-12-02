#!/bin/bash
# Misc lookups for the SoC driver reconstruction.
V=~/ota-work/apctv/vmx/vmlinux
gdb -q -batch -nx -ex "ptype enum nsi_pmu" -ex "print sizeof(pmu_name)/sizeof(pmu_name[0])" -ex "print pmu_name" \
  -ex "print sunxi_nsi_matches" -ex "print nsi_pmu_class" -ex "info address nsi_pmu_class" $V 2>&1 | grep -v "^warning"
echo "=== ueventd"
grep -n -iE "nsi|sram|hwmon|ephy|dump|sunxi_soc|sys_info" ~/ota-work/tree/july/vendor/ueventd.rc
echo "=== dts"
grep -n -iE "nsi-controller|sram_ctrl|sram-controller|ephy|sunxi-dump|dump_reg|ac200|eth@4500000" ~/ota-work/dt/sunxi.dts | head -40

cd ~/ota-work/kre/se
which sesearch seinfo
for t in dtv_device graphics_device sunxi_smc_device motor root_block_device i2c_device drm_heap_device sysfs_fan " sysfs " ; do echo "=== $t"; grep -E "^\(allow .*${t}" vendor_sepolicy.cil | grep -vE "^\(allow (init|ueventd|vendor_init|kernel) " | head -25; done
echo "=== typeattributeset appdomain-ish"; grep -E "\(typeattributeset (dtv_device|graphics_device|sunxi_smc_device|motor)" vendor_sepolicy.cil
grep -E "permissive" vendor_sepolicy.cil | head

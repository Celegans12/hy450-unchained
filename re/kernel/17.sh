cd ~/ota-work/kre/se
debugfs -R "dump /system/etc/selinux/plat_sepolicy.cil plat_sepolicy.cil" ~/ota-work/apctv/lp/system_a.img 2>/dev/null
for d in system_app platform_app priv_app untrusted_app_all appdomain; do echo "== $d -> sysfs (plat)"; grep -E "^\(allow $d sysfs " plat_sepolicy.cil; grep -E "^\(allow ${d}(_30_0)? sysfs(_30_0)? " vendor_sepolicy.cil; done
echo "== neverallow sysfs write"; grep -E "^\(neverallow.*sysfs .*write" plat_sepolicy.cil | head -5
echo "== priv_app vendor allows"; grep -E "^\(allow priv_app_30_0" vendor_sepolicy.cil | head -40
echo "== system_app vendor allows"; grep -E "^\(allow system_app_30_0" vendor_sepolicy.cil | head -60
echo "== platform_app vendor allows"; grep -E "^\(allow platform_app_30_0" vendor_sepolicy.cil | head -40
echo "== untrusted_app vendor allows"; grep -E "^\(allow (untrusted_app|appdomain|untrusted_app_all)" vendor_sepolicy.cil | head -40

cd ~/ota-work/julyx; LP=~/ota-work/apctv/lp
debugfs -R "ls /" $LP/vendor_a.img 2>/dev/null | tr -s ' ' '\n' | grep -i prop
for f in /default.prop /build.prop /odm/etc/build.prop /etc/build.prop; do debugfs -R "cat $f" $LP/vendor_a.img 2>/dev/null; done > vendor.allprops
debugfs -R "cat /system/etc/prop.default" $LP/system_a.img > system.default.prop 2>/dev/null
debugfs -R "cat /etc/build.prop" $LP/product_a.img > product.allprops 2>/dev/null
grep -h -E "dbgserver|selinux|debuggable|ro.secure|adb|logpersist|crashdump|kernel_log|console|tcp.port|usb.config|ro.boot" vendor.allprops system.default.prop product.allprops system.build.prop | sort -u | head -30
wc -l vendor.allprops system.default.prop product.allprops

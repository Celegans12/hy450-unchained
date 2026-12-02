W=~/ota-work; cd $W/kre
debugfs -R "dump /system/bin/init sys_init" $W/apctv/lp/system_a.img 2>/dev/null
ls -la sys_init
for f in sys_init $W/apctv/rd/init; do echo "== $f"; strings -n 6 $f | grep -iE "androidboot.selinux|selinux=|permissive|ALLOW_PERM|enforcing" | head; done
grep -a -o "ro.build.type=[a-z]*" $W/apctv/rd/prop.default $W/apctv/rd/default.prop 2>/dev/null
debugfs -R "dump /system/build.prop sys_build.prop" $W/apctv/lp/system_a.img 2>/dev/null; grep -E "ro.build.type|ro.debuggable|ro.secure|ro.adb.secure" sys_build.prop $W/apctv/rd/prop.default

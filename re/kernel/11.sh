O=~/ota-work/kre; cd $O/etc
echo "== ueventd.rc (vendor) permissive"; grep -nE "06[67]6|0777|0666|0664" ueventd.rc
echo "== system ueventd"; debugfs -R "dump /system/etc/ueventd.rc sys_ueventd.rc" ~/ota-work/apctv/lp/system_a.img 2>/dev/null; grep -nE "0666|0777" sys_ueventd.rc | head -40
echo "== vendor init rc chmod/write permissive"; grep -nE "chmod 0?(666|777|664|766)|chmod 0777|chmod 0666|write /proc|write /sys" init/*.rc | head -150
echo "== root ramdisk rc"; ls ~/ota-work/apctv/rd/*.rc; grep -nE "chmod 0?(666|777)|panic|kptr|dmesg_restrict|perf_event|selinux|kallsyms" ~/ota-work/apctv/rd/*.rc ~/ota-work/apctv/rd/system/etc/init/hw/*.rc 2>/dev/null | head -60

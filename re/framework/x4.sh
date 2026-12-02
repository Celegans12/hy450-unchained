#!/bin/bash
# Native string analysis: init, adbd, surfaceflinger, props
N=~/ota-work/julyx/native; A=~/ota-work/julyx/apex; J=~/ota-work/julyx
R=<project>/re/framework
echo "### props (adb/debug/secure)"
grep -hE "adb|debuggable|ro.secure|security_patch|build.type|build.tags|selinux|vendor.security|vndk" $J/system.default.prop $J/system.build.prop $J/vendor.build.prop $J/vendor.allprops 2>/dev/null | sort -u
echo "### apex manifest versions"
for a in $A/*; do echo "$(basename $a) $(python3 -c "import sys;d=open('$a/apex_manifest.pb','rb').read();print(d[:80])")"; done
echo "### init: oem/customer/vendor strings"
strings -n 5 $N/bin_init > $R/init.strings
grep -nE "oem|customer|htc|hotack|aw_|softwinner|magcubic|/Reserve|hotel" $R/init.strings | head -40
echo "### init: builtin keyword candidates (around class_start)"
grep -nE "^(bootchart|chmod|chown|class_[a-z_]+|copy|copy_per_line|domainname|enable|exec|exec_background|exec_start|export|hostname|ifup|init_user0|insmod|interface_[a-z]+|load_[a-z_]+|loglevel|mark_post_data|mkdir|mount_all|mount|perform_apex_config|umount|umount_all|readahead|remount_userdata|restart|restorecon|restorecon_recursive|rm|rmdir|setprop|setrlimit|start|stop|swapon_all|enter_default_mount_ns|symlink|sysclktz|trigger|verity_update_state|wait|wait_for_prop|write|[a-z_]{3,24})$" $R/init.strings | awk -F: '$1>0' > $R/init_words.txt
wc -l $R/init_words.txt
echo "### init property files loaded"
grep -nE "\.prop$|build\.prop|default\.prop|prop\b" $R/init.strings | head -40
echo "### adbd"
strings -n 5 $A/com.android.adbd/bin/adbd > $R/adbd.strings
grep -nE "adb.secure|auth_required|adb_keys|tls_server|ro.debuggable|service.adb|persist.adb|allow|bypass|htc|hotack|softwinner|magcubic|ALLOW|secure" $R/adbd.strings | head -40
sha256sum $A/com.android.adbd/bin/adbd
echo "### surfaceflinger keystone"
strings -n 5 $N/lib_libsurfaceflinger.so > $R/libsurfaceflinger.strings
grep -nE "[Kk]ey[Ss]tone|keystone|1050|hisi|persist\.(sys|hisi)|htc|tpjz|correct" $R/libsurfaceflinger.strings | head -40
readelf -Ws --dyn-syms $N/lib_libsurfaceflinger.so | c++filt | grep -iE "keystone|KeyStone|tp_|Trapez" | head
echo "### libgui"
strings -n 5 $N/lib_libgui.so | grep -iE "keystone|htc|hisi|softwinner|aw_|persist" | head
readelf -Ws --dyn-syms $N/lib_libgui.so | c++filt | grep -iE "keystone|Aw|Hisi|Prj" | head

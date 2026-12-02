W=~/ota-work/julyx; cd $W; LP=~/ota-work/apctv/lp
debugfs -R "dump /system/lib/libsurfaceflinger.so slib/libsurfaceflinger.so" $LP/system_a.img >/dev/null 2>&1
strings -n5 slib/libsurfaceflinger.so | grep -i -E "keystone|tp_correct|corner|correct|warp|trapez" | head -20
echo "== July services.jar dex strings"
unzip -p fw/framework/services.jar 'classes*.dex' | strings -n6 | grep -E "hotel_server_run|efect_tp_correct|com.htc.set_fan_power|hotack_keystone|projective_mode|switch_bt_speaker|replace_ok" | sort -u
unzip -p fw/framework/framework.jar 'classes*.dex' | strings -n6 | grep -E "grant_permission_apps|allow_skip_permissions_review|porvider_whitelist" | sort -u
unzip -p fw/framework/framework-res.apk AndroidManifest.xml | strings -n6 -e l | grep -E "com.htc|hotack|projective" | head

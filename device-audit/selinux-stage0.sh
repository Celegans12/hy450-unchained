#!/system/bin/sh
# SELinux Stage 0 (read-only capture, re/selinux/REPORT.md). Run AFTER using every feature once:
# volume up/down + reboot persistence, every IR remote key, BT remote + voice search, autofocus,
# keystone (vendor + Guard), screensaver lamp-off and wake, power-key menu, Wi-Fi, BT speaker mode,
# casting (AirPlay/DLNA/Miracast), USB stick playback, YouTube, HDMI input, Guard picture screen.
# Output: /data/local/tmp/stage0/ (pull to device-audit/selinux-stage0-<date>/).
O=/data/local/tmp/stage0; rm -rf $O; mkdir -p $O
dmesg | grep "avc: denied" > $O/avc-dmesg.txt
logcat -d -b all | grep "avc: denied" > $O/avc-logcat.txt
ls -Z /sys/class/prj/ > $O/z-prj.txt 2>&1
ls -Z /dev | grep -E ":device:|hidraw|hidtvreg|cpu_comm|demux|cedar|mali|snd" > $O/z-dev.txt 2>&1
ls -laZ /data/vendor/hy450 /data/vendor/HBG 2>&1 > $O/z-data.txt
getprop > $O/getprop.txt
magisk --preinit-device > $O/magisk-preinit.txt 2>&1
ls -la /data/adb/modules/hy450_hardening/ > $O/module-files.txt
getenforce > $O/getenforce.txt; uptime > $O/uptime.txt
chmod -R a+r $O; ls -la $O; wc -l $O/avc-*.txt

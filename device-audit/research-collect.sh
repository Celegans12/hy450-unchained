#!/system/bin/sh
# Read-only data collection for the research agents (2026-12-02). Output: /data/local/tmp/rc/
O=/data/local/tmp/rc; rm -rf $O; mkdir -p $O
# SELinux: every avc denial since boot (full text), current policy files
dmesg | grep "avc: denied" > $O/avc-dmesg.txt
logcat -d -b all | grep "avc: denied" > $O/avc-logcat.txt
ls -lZ /system/etc/selinux /vendor/etc/selinux /odm/etc/selinux 2>/dev/null > $O/selinux-files.txt
getenforce > $O/getenforce.txt
# systemmix: service, process, binder name, users
getprop | grep -i systemmix > $O/systemmix-props.txt
ps -A -o USER,PID,PPID,NAME | grep -iE "systemmix" >> $O/systemmix-props.txt
service list 2>/dev/null | grep -iE "mix|hotack|htc|prj|tv" > $O/service-list.txt
lshal 2>/dev/null | grep -iE "tvserver|homlet|hotack|mix|display" > $O/lshal.txt
cat /system/etc/init/systemmix.rc > $O/systemmix.rc 2>&1
for p in $(pidof systemmixservice); do ls -l /proc/$p/fd > $O/systemmix-fds.txt 2>&1; cat /proc/$p/status | grep -E "Uid|Groups" >> $O/systemmix-fds.txt; done
# ALSA controls (lip-sync DelayLine, volume)
for c in /proc/asound/card*; do echo "== $c $(cat $c/id)"; done > $O/alsa-cards.txt
tinymix -D 0 2>/dev/null > $O/tinymix-c0.txt; tinymix -D 4 2>/dev/null > $O/tinymix-c4.txt
cat /proc/asound/cards >> $O/alsa-cards.txt
# Keystone / display props, tv inputs
getprop | grep -iE "keystone|display|tpry|hdmi|tv\.|source|picture|pq" > $O/display-props.txt
dumpsys tv_input > $O/tv_input.txt 2>&1
settings list global > $O/settings-global.txt; settings list system > $O/settings-system.txt; settings list secure > $O/settings-secure.txt
chmod -R a+r $O
ls -la $O

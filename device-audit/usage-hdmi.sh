#!/system/bin/sh
# Opens the vendor live-TV app (HDMI source, no cable) while the watcher runs, then home.
L() { echo "$(cut -d. -f1 /proc/uptime) $*" >> /data/local/tmp/nodes-watch.txt; echo "$*"; }
grep -q DONE /data/local/tmp/nodes-watch.txt && { nohup sh /data/local/tmp/nodes-watch.sh 70 >/dev/null 2>&1 & sleep 2; }
L "STEP awlivetv (HDMI, no cable)"
am start -n com.softwinner.awlivetv/.MainActivity 2>&1 | tail -1
sleep 25
dumpsys activity activities | grep -m1 mResumedActivity
L "STEP home"; input keyevent KEYCODE_HOME; sleep 4
L "STEP end2"

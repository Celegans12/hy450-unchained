#!/system/bin/sh
# Drives normal use while nodes-watch.sh records device holders. Ends on the home screen.
# Creates and then deletes /sdcard/Movies/hytest.mp4. No settings are changed on purpose.
L() { echo "$(cut -d. -f1 /proc/uptime) $*" >> /data/local/tmp/nodes-watch.txt; echo "$*"; }
nohup sh /data/local/tmp/nodes-watch.sh 200 >/dev/null 2>&1 &
sleep 2
L "STEP wake"; input keyevent KEYCODE_WAKEUP; sleep 3; input keyevent KEYCODE_HOME; sleep 3
L "STEP screenrecord (HW encoder)"; mkdir -p /sdcard/Movies; screenrecord --time-limit 8 /sdcard/Movies/hytest.mp4; ls -l /sdcard/Movies/hytest.mp4
L "STEP play in TvdVideo (HW decoder)"
am start -a android.intent.action.VIEW -d file:///sdcard/Movies/hytest.mp4 -t video/mp4 -p com.softwinner.TvdVideo 2>&1 | tail -1
sleep 20
L "STEP keystone screen"; input keyevent KEYCODE_HOME; sleep 2
am start -n com.htc.magcubicos/com.htc.magcubicos.activity.CorrectionActivity 2>&1 | tail -1; sleep 10
input keyevent KEYCODE_BACK; sleep 2
L "STEP HDMI1 (no cable)"
am start -a android.intent.action.VIEW -d "content://android.media.tv/passthrough/com.softwinner.vis%2F.HdmiInputService%2FHW1" 2>&1 | tail -1
sleep 25
L "STEP home"; input keyevent KEYCODE_HOME; sleep 5
rm -f /sdcard/Movies/hytest.mp4
L "STEP end"

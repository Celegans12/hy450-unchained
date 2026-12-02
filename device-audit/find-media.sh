#!/system/bin/sh
# Read-only: find a local video, and the HDMI/TV input activities.
find /sdcard /oem /system/media /product/media /vendor/media -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.ts' -o -iname '*.webm' \) 2>/dev/null | head
pm list packages | grep -iE "tv|input|hdmi|source|livetv|tvd"
cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.LAUNCHER 2>/dev/null | grep -iE "name=.*(tv|hdmi|source|input)" | head
dumpsys tv_input 2>/dev/null | grep -iE "inputid|hdmi|TvInputInfo" | head
tail -1 /data/local/tmp/nodes-watch.txt; getprop htc.screensave.running

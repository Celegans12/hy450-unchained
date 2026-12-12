#!/system/bin/sh
# Benchmark of the eMMC install, build 3d (2026-12-12): copy of perf-20261211/final_bench.sh, same tests. Run as root
# fresh boot with the next-build settings applied. Output: /data/local/tmp/final_bench.txt
O=/data/local/tmp/final_bench.txt; B=/data/local/tmp/codecbench; C=/data/local/tmp/clips
up() { cut -d' ' -f1 /proc/uptime; }
dt() { awk "BEGIN{printf \"%.2f\", $2-$1}"; }
tc() { echo $(( $(cat /sys/class/thermal/thermal_zone0/temp) / 1000 )); }
exec > $O 2>&1
echo "date=$(date) $(uptime)"; echo "build $(getprop ro.build.fingerprint) kernel $(uname -r)"
echo "== boot"; logcat -b events -d | grep -E "boot_progress_(start|enable_screen)" | tail -2
echo "== memory at $(up) s"; grep -E "MemTotal|MemAvailable|SwapTotal|CmaTotal" /proc/meminfo
svc power stayon true; input keyevent KEYCODE_WAKEUP; input keyevent KEYCODE_HOME; sleep 60
echo "== idle 30 s (home screen, screen on): temp start $(tc) C"
s1=$(head -1 /proc/stat); sleep 30; s2=$(head -1 /proc/stat)
echo "$s1" "$s2" | awk '{b1=$2+$3+$4+$7+$8; t1=b1+$5+$6; b2=$13+$14+$15+$18+$19; t2=b2+$16+$17; printf "idle CPU busy: %.1f %% of 4 cores\n", 100*(b2-b1)/(t2-t1)}'
echo "idle temp: $(tc) C"
echo "== CPU single core (sha256 of 256 MB)"
for i in 1 2 3; do a=$(up); dd if=/dev/zero bs=1048576 count=256 2>/dev/null | sha256sum >/dev/null; b=$(up); echo "sha256 run$i: $(dt $a $b) s"; done
echo "== CPU 4 cores (4 x sha256 256 MB)"
for i in 1 2; do a=$(up); for j in 1 2 3 4; do (dd if=/dev/zero bs=1048576 count=256 2>/dev/null | sha256sum >/dev/null) & done; wait; b=$(up); echo "4x sha256 run$i: $(dt $a $b) s"; done
echo "== storage read (hy450_system on the eMMC, 256 MB, cache dropped)"
for i in 1 2; do sync; echo 3 > /proc/sys/vm/drop_caches; a=$(up); dd if=/dev/block/by-name/hy450_system of=/dev/null bs=1048576 count=256 skip=$((i*300)) 2>/dev/null; b=$(up); echo "read 256 MB: $(dt $a $b) s"; done
echo "== app starts (am start -W, ms)"
for pkg in com.google.android.youtube.tv/com.google.android.apps.youtube.tv.activity.ShellActivity com.android.vending/com.google.android.finsky.tvmainactivity.TvMainActivity com.android.tv.settings/.MainSettings; do
  p=${pkg%%/*}
  for run in 1 2 3; do
    am force-stop $p; sleep 3; c=$(am start -W -n $pkg 2>/dev/null | grep TotalTime | awk '{print $2}'); sleep 5
    input keyevent KEYCODE_HOME; sleep 3
    w=$(am start -W -n $pkg 2>/dev/null | grep TotalTime | awk '{print $2}'); sleep 3; input keyevent KEYCODE_HOME; sleep 3
    echo "$p run$run: cold ${c} warm ${w}"
  done
done
echo "== return to home (hot, ms)"
for i in 1 2 3; do am start -n com.android.tv.settings/.MainSettings >/dev/null; sleep 4; am start -W -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep TotalTime; sleep 3; done
echo "== UI frames: TV Settings, 30 DPAD presses (gfxinfo)"
am start -n com.android.tv.settings/.MainSettings >/dev/null; sleep 4; dumpsys gfxinfo com.android.tv.settings reset >/dev/null
for i in $(seq 1 15); do input keyevent KEYCODE_DPAD_DOWN; sleep 0.4; done; for i in $(seq 1 15); do input keyevent KEYCODE_DPAD_UP; sleep 0.4; done
dumpsys gfxinfo com.android.tv.settings | grep -E "Total frames|Janky frames:|50th percentile|90th percentile|99th percentile|50th gpu"
input keyevent KEYCODE_HOME; sleep 3
echo "== decoders (codecbench fast 10 s: fps)"
for f in same_h264_1080p.mp4 h264_1080p30.mp4 h264_1080p60.mp4 vp9_1080p60.webm hevc_1080p30.mp4 same_hevc_2160p.mp4 av1_1080p30.mp4 vp8_1080p30.webm mpeg4_1080p30.mp4; do
  while [ $(cat /sys/class/thermal/thermal_zone0/temp) -gt 90000 ]; do sleep 5; done
  r=$($B $C/$f fast 10 2>&1 | grep RESULT); echo "$f: ${r#*decoder=}  (temp after $(tc) C)"
done
echo "== memory end"; grep MemAvailable /proc/meminfo
echo "== top PSS"; dumpsys meminfo -s 2>/dev/null | sed -n '/Total PSS by process/,/Total PSS by OOM/p' | head -16
svc power stayon false
echo "== done $(uptime)"

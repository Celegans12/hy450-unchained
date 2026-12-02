#!/system/bin/sh
# Before/after benchmark for OTA v3 (init_on_free=1). Read-only apart from starting/stopping apps.
# usage: ota-bench.sh <label>    output: /data/local/tmp/ota-bench-<label>.txt
OUT=/data/local/tmp/ota-bench-${1:-run}.txt
exec > $OUT 2>&1
T=/data/local/tmp
up() { cut -d' ' -f1 /proc/uptime; }
echo "label=$1 date=$(date) $(uptime)"
echo "cmdline init_on_free: $(grep -o 'init_on_free=[0-9]' /proc/cmdline || echo absent)"
dmesg | grep -m1 "mem auto-init"
echo "== boot (events log, ms since boot)"; logcat -b events -d | grep -E "boot_progress_(start|enable_screen)" | tail -2
echo "== memory"; grep -E "MemTotal|MemFree|MemAvailable" /proc/meminfo
echo "== temp start $(cat /sys/class/thermal/thermal_zone0/temp)"
input keyevent KEYCODE_WAKEUP; input keyevent KEYCODE_HOME; sleep 5
echo "== CPU control (sha256 of 256 MB zeros)"
for i in 1 2 3; do a=$(up); dd if=/dev/zero bs=1048576 count=256 2>/dev/null | sha256sum >/dev/null; b=$(up); echo "sha256 run$i: $(echo "$b - $a" | bc 2>/dev/null || awk "BEGIN{print $b-$a}") s"; done
echo "== memory churn (64 MB alloc/touch/free x 40)"
chmod 755 $T/memchurn
for i in 1 2 3; do $T/memchurn 64 40; done
echo "== app cold starts (am start -W TotalTime ms)"
YT=$(cmd package resolve-activity --brief -c android.intent.category.LEANBACK_LAUNCHER com.google.android.youtube.tv | tail -1)
VLC=org.videolan.vlc/.StartActivity
STORE=com.android.vending/com.google.android.finsky.tvmainactivity.TvMainActivity
for comp in $VLC $STORE $YT; do
  pkg=${comp%%/*}
  for i in 1 2 3; do
    am force-stop $pkg; sleep 3
    t=$(am start -W -n $comp 2>/dev/null | grep -E "TotalTime" | awk '{print $2}')
    echo "$comp run$i: ${t}ms"; sleep 4
  done
  input keyevent KEYCODE_HOME; sleep 3
done
echo "== memory after"; grep -E "MemFree|MemAvailable" /proc/meminfo
echo "== temp end $(cat /sys/class/thermal/thermal_zone0/temp)"
echo "== done $(uptime)"

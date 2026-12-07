#!/system/bin/sh
# On the device: every clip in /data/local/tmp/clips, fast (max fps) and paced (real time: CPU % of 4 cores,
# codec-service CPU % of one core, late frames, temperature at the end). 2026-12-07.
cd /data/local/tmp
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }
for f in clips/*; do
  r=$(./codecbench $f fast 2>&1 | grep RESULT)
  echo "$(basename $f) FAST $(echo "$r" | sed 's/.*decoder=//')"
  case "$r" in *CONFIGURE_FAILED*|*NONE*|"") continue;; esac
  a=$(head -1 /proc/stat); s1=$(svc)
  r=$(./codecbench $f paced 2>&1 | grep RESULT)
  b=$(head -1 /proc/stat); s2=$(svc)
  late=$(echo "$r" | sed 's/.*\(late=[0-9]* max_late_ms=[0-9]*\).*/\1/')
  echo "$a $b" | awk -v s=$((s2-s1)) -v l="$late" -v t=$(cat /sys/class/thermal/thermal_zone0/temp) '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  PACED cpu=%.0f%% of 4 cores, codec svc=%.0f%% of 1 core, %s, temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t/1000}'
done

#!/system/bin/sh
# onscreen.sh: paced on-screen HEVC 1080p playback (codec -T, SurfaceFlinger + video plane), AFBC vs linear:
# CPU of the codec service, SurfaceFlinger, composer (% of one core) and of all 4 cores.
cd /data/local/tmp/afbc
st() { cat /proc/$(pidof $1)/stat 2>/dev/null | awk '{print $14+$15}'; }
for a in true false true false; do
  setprop persist.vendor.ffmpeg_codec2.afbc $a
  c1=$(st android.hardware.media.c2-service-ffmpeg); s1=$(st surfaceflinger); h1=$(st android.hardware.composer.hwc3-service.drm); t1=$(head -n1 /proc/stat)
  r=$(./codec -v -T /data/local/tmp/clips/hevc_1080p30.mp4 2>&1 | grep fps)
  c2=$(st android.hardware.media.c2-service-ffmpeg); s2=$(st surfaceflinger); h2=$(st android.hardware.composer.hwc3-service.drm); t2=$(head -n1 /proc/stat)
  echo "$t1 $t2" | awk -v a=$a -v c=$((c2-c1)) -v s=$((s2-s1)) -v h=$((h2-h1)) -v r="$r" -v T=$(cat /sys/class/thermal/thermal_zone0/temp) '{x=0;for(i=2;i<=8;i++)x+=$i; y=0;for(i=13;i<=19;i++)y+=$i; d=y-x; idle=$16-$5; printf "afbc=%s codec=%.1f%% sf=%.1f%% hwc=%.1f%% (of 1 core) total=%.1f%% of 4, %s, %d C\n", a, 400*c/d, 400*s/d, 400*h/d, 100*(d-idle)/d, r, T/1000}'
done
setprop persist.vendor.ffmpeg_codec2.afbc false

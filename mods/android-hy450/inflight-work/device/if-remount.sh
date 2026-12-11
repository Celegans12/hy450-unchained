#!/system/bin/sh
# Lazy-unmount stale bind mounts (files replaced underneath) and bind the current files again.
A=/apex/com.android.hardware.media.c2.ffmpeg
D=/data/local/tmp/inflight
for f in bin/hw/android.hardware.media.c2-service-ffmpeg lib64/libavcodec.so lib64/libavutil.so lib64/libffmpeg_utils.so; do
  t=$A/$f
  while grep -q " $t " /proc/mounts; do umount -l "$t" || break; done
done
grep " $A/" /proc/mounts
sh $D/if-live.sh on

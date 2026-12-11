#!/bin/bash
# V2 zero-copy device round (Git Bash, Windows adb). Only when the user has said the projector is free.
#   08_device_round.sh push     push binaries/libs/scripts/clips to /data/local/tmp/zc (no partition writes)
#   08_device_round.sh on|off   bind-mount the new codec service over the APEX files / undo
#   08_device_round.sh test     zc-test.sh all + logcat + dmesg, results pulled to ../results/<time>
set -u
export MSYS_NO_PATHCONV=1
W=$(cd "$(dirname "$0")/.." && pwd -W)
DEV=<projector-ip>:5555
A="adb -s $DEV"

case "${1:-}" in
push)
  adb connect $DEV
  $A root; sleep 2; adb connect $DEV
  $A shell mkdir -p /data/local/tmp/zc/clips /data/local/tmp/zc/res
  for f in android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so; do
    $A push "$W/out/$f" /data/local/tmp/zc/
  done
  $A push "$W/device/zc-live.sh" /data/local/tmp/zc/
  $A push "$W/device/zc-test.sh" /data/local/tmp/zc/
  $A push "$W/../tools/codecbench/codecbench" /data/local/tmp/zc/
  for c in "$W"/clips/*; do $A push "$c" /data/local/tmp/zc/clips/; done
  $A shell 'cd /data/local/tmp/zc && sha256sum android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so'
  cat "$W/out/SHA256SUMS"
  ;;
on|off|status)
  $A shell sh /data/local/tmp/zc/zc-live.sh "$1"
  ;;
test)
  T=$W/results/$(date +%Y%m%d-%H%M)
  mkdir -p "$T"
  $A shell setprop persist.vendor.ffmpeg_codec2.v4l2.request true
  $A logcat -c
  $A shell dmesg -c > /dev/null
  $A shell sh /data/local/tmp/zc/zc-test.sh all | tee "$T/summary.txt"
  $A logcat -d -b all > "$T/logcat.txt"
  $A shell dmesg > "$T/dmesg.txt"
  $A pull /data/local/tmp/zc/res "$T/" > /dev/null
  grep -E 'zero-copy|external buffers|DMABUF|External buffer|CAPTURE slot|still in use' "$T/logcat.txt" | sort | uniq -c | sort -rn | head -n 40
  echo "results: $T"
  ;;
*)
  echo "usage: $0 push|on|off|status|test"; exit 2 ;;
esac

#!/bin/bash
# Frames-in-flight device round (Git Bash, Windows adb; root via su 0). No partition writes, no reboot.
#   08_device_round.sh push            push binaries/libs/scripts + the reschange clips
#   08_device_round.sh on|off|status   bind-mount the new codec service over the APEX files / undo
#   08_device_round.sh check|perf TAG  run if-test.sh on the device, pull results to ../results/TAG
#   08_device_round.sh prop VALUE      persist.vendor.ffmpeg_codec2.inflight (empty value = clear)
export MSYS_NO_PATHCONV=1
W=<project>/mods/android-hy450/inflight-work
DEV=<projector-ip>:5555
A="adb -s $DEV"
adb connect $DEV > /dev/null
su0() { $A shell su 0 sh "$@"; }
case "${1:-}" in
push)
  # never overwrite files that are bind-mounted (the service then fails to link and crash-loops; 2026-12-08)
  if $A shell su 0 grep -q c2.ffmpeg/lib64 /proc/mounts; then echo "bind mounts active: run 'off' first"; exit 1; fi
  $A shell mkdir -p /data/local/tmp/inflight/res
  for f in android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so; do
    $A push "$W/out/$f" /data/local/tmp/inflight/ > /dev/null
  done
  $A push "$W/device/if-live.sh" /data/local/tmp/inflight/ > /dev/null
  $A push "$W/device/if-test.sh" /data/local/tmp/inflight/ > /dev/null
  $A push "<project>/mods/android-hy450/tools/codecbench/codecbench" /data/local/tmp/inflight/ > /dev/null; $A shell chmod 755 /data/local/tmp/inflight/codecbench
  for c in h264_reschange.ts vp9_reschange.webm; do
    $A push "<project>/mods/android-hy450/zerocopy-work/clips/$c" /data/local/tmp/clips/ > /dev/null
  done
  $A shell 'cd /data/local/tmp/inflight && sha256sum android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so'
  cat "$W/out/SHA256SUMS"
  ;;
on|off|status)
  su0 /data/local/tmp/inflight/if-live.sh "$1" ;;
prop)
  $A shell su 0 setprop persist.vendor.ffmpeg_codec2.inflight "'${2:-}'"; $A shell getprop persist.vendor.ffmpeg_codec2.inflight ;;
check|perf)
  T=${2:?tag}
  mkdir -p "$W/results/$T"
  $A logcat -c
  su0 /data/local/tmp/inflight/if-test.sh "$1" "$T" "${3:-}" | tee -a "$W/results/$T/$1.txt"
  $A logcat -d -b main,system,crash > "$W/results/$T/logcat-$1.txt"
  $A pull /data/local/tmp/inflight/res/$T "$W/results/" > /dev/null
  grep -E 'frames in flight|zero-copy:|failed|Failed|FATAL|SIGSEGV|SIGABRT' "$W/results/$T/logcat-$1.txt" | sed 's/^.\{19\}//' | sort | uniq -c | sort -rn | head -n 15
  ;;
*) echo "usage: $0 push|on|off|status|check TAG|perf TAG|prop V"; exit 2 ;;
esac

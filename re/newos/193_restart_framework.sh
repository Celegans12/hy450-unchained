#!/bin/bash
# Restart the Android framework on the running HY450 without a reboot (no FEL round needed), in the order that
# keeps audio and codecs working (2026-12-07: a plain `stop; start` left audioserver with no output thread -> YouTube
# rejects every audio format -> "This video format is not supported"; the codec services kept old state).
#   bash 193_restart_framework.sh [adb-serial]   (default <projector-ip>:5555)
D=${1:-<projector-ip>:5555}
adb -s $D shell 'su 0 sh -c "
stop
stop vendor.audio-rpi; stop vendor.audio-effect-rpi; stop vendor.media.c2.ffmpeg; stop media.swcodec
start vendor.audio-effect-rpi; start vendor.audio-rpi; start vendor.media.c2.ffmpeg; start media.swcodec
sleep 2
start
"'
sleep 5; for i in $(seq 1 30); do adb connect $D >/dev/null 2>&1; [ "$(adb -s $D shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 4; done
adb -s $D shell 'echo boot_completed=$(getprop sys.boot_completed) audio_outputs=$(dumpsys media.audio_flinger | grep -c "Output thread"); cmd audio set-volume 3 1 >/dev/null'

#!/bin/bash
# Read-only status of the running Android build.
date
head -1 ~/aosp17/build-rpi5tv.log
tail -c 2000 ~/aosp17/build-rpi5tv.log | tr '\r' '\n' | grep -v '^\s*$' | tail -6
free -g | sed -n '1,3p'
echo "soong_build RSS: $(ps -o rss= -C soong_build 2>/dev/null | awk '{s+=$1} END{printf "%.1f GB", s/1048576}')"
echo "ninja/siso running: $(pgrep -c -f 'siso|ninja')  clang jobs: $(pgrep -c clang)  java jobs: $(pgrep -c java)"
du -sh ~/aosp17/out 2>/dev/null

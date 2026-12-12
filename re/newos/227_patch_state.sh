#!/bin/bash
# Report each mapped Android patch's state in ~/aosp17: applied / clean-to-apply / CONFLICT. Writes nothing.
A=~/aosp17; P=<project>/mods/android-hy450/patches
for x in 0054:external/drm_hwcomposer 0055:external/ffmpeg 0056:external/ffmpeg_codec2 0057:packages/apps/TvSettings 0058:external/ffmpeg 0059:external/ffmpeg_codec2; do
  n=${x%%:*}; r=${x#*:}; p=$(ls $P/$n-*.patch)
  if git -C $A/$r apply -R --check $p 2>/dev/null; then s=applied
  elif git -C $A/$r apply --check $p 2>/dev/null; then s=clean-to-apply; else s=CONFLICT; fi
  echo "$n $r $s"
done
for r in external/ffmpeg external/ffmpeg_codec2 packages/apps/TvSettings; do echo "== $r"; git -C $A/$r status --short | head; done
pgrep -af "[s]oong_ui|[n]inja" | head -3

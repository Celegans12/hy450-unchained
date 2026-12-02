#!/system/bin/sh
# Read-only: which decoder VLC used for the samples, and what hy450fix saw.
logcat -d | grep -oE "makeComponentInstance\([^)]*\)|OMX\.allwinner\.video\.decoder\.[a-z0-9]+|c2\.android\.[a-z0-9.]+|H265DecoderInit|Vp9DecoderInit|VP9|codec *= *[A-Z0-9]+" | sort | uniq -c
logcat -d | grep -iE "vlc|libvlc" | grep -iE "mediacodec|omx|decoder|hevc|vp9|avcodec" | tail -8
echo "== hy450fix"; head -1 /proc/hy450fix
grep -E "^cedar|DENIED" /proc/hy450fix
echo "== denials in kernel log"; dmesg | grep "hy450fix: denied" | tail -5

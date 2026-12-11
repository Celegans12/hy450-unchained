#!/system/bin/sh
# Device (root): retry HDMI direct mode with DRM atomic/KMS debug on, to see why the composer's second commit with
# the ring layer is refused (2026-12-11). Restores drm.debug=0 afterwards.
D=/sys/module/drm/parameters/debug
dmesg -C
echo 0x14 > $D            # KMS (0x04) + ATOMIC (0x10)
logcat -c
am force-stop org.hy450.hdmi
am start -n org.hy450.hdmi/.MainActivity >/dev/null
sleep 14
echo 0 > $D
echo "== app/composer"; logcat -d -s HY450Hdmi drmhwc | tail -8
echo "== kernel: failures"; dmesg | grep -i -E "fail|invalid|einval|-22|-95|-34|ring|hdmi-ring|check" | grep -v "audit" | head -30
echo "== kernel: lines $(dmesg | wc -l)"
dmesg > /data/local/tmp/hd/drmdebug.txt

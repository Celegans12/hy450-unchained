#!/system/bin/sh
# Read-only: list codec mixer controls and values (no writes).
cat /proc/asound/cards
for c in 0 1 2 3; do [ -e /dev/snd/controlC$c ] && { echo "== card $c"; tinymix -D $c 2>/dev/null | grep -iE "speaker|headphone|dac|adc|digital|lineout|hub|src|swap|hdmi audio" ; }; done
ls -l /sys/devices/platform/soc*/*2030000*/audiocodec 2>/dev/null | head

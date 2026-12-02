#!/bin/bash
# What drives the HY450 speakers? Codec node + any amp/PA properties + i2c devices in the stock DT.
D=~/ota-work/dt/sunxi.dts
grep -n -iE "codec@|sndcodec|spk|pa_|pa-|amp|ntp|tas|aw87|aw88|cs35|max98|hp_|lineout|speaker" $D | grep -vE "clamp|sample|camera" | head -40
echo "== enabled i2c children"
awk '/i2c@|twi@/{n=$0} /compatible/ && n{print n" :: "$0}' $D | grep -vE "allwinner,sun50iw12-twi|sunxi-twi" | head -20

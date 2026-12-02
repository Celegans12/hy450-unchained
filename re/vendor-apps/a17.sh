#!/bin/bash
A=~/ota-work/vapps/apk/MagcubicOS/MagcubicOS.apk
aapt dump --values resources $A 2>/dev/null > /tmp/mag_res.txt
for n in picture_mode_values picture_mode_values_no_custom time_off_value screen_saver_value; do
 echo "== $n"; grep -A14 "array/$n:" /tmp/mag_res.txt | grep -E "\"|\(string|\(dec|int" | head -12
done
grep -B2 -A10 "array/soundMode_name:" /tmp/mag_res.txt | grep -E '"' | head -8

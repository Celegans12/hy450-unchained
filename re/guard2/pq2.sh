#!/bin/bash
D=~/ota-work/vapps/jadx/MagcubicOS
ls $D; ls $D/resources 2>/dev/null | head
f=$(grep -rl 'name="picture_mode_values"' $D 2>/dev/null | head -3); echo "$f"
for x in $f; do grep -n -A12 -E 'name="(picture_mode_values|picture_mode_choices|colortemp_choices)"' $x | head -50; done
S=$D/sources/com/htc/magcubicos/activity/DisplaySettingsActivity.java
sed -n 130,175p $S | cut -c1-200; sed -n 340,372p $S | cut -c1-200; sed -n 735,830p $S | cut -c1-200

#!/bin/bash
D=~/ota-work/vapps/jadx/MagcubicOS
grep -n -E 'pqControl\.|PrjScreen\.|SystemProperties\.(set|get)|Settings\.(System|Global)\.put' $D/sources/com/htc/magcubicos/activity/DisplaySettingsActivity.java | cut -c1-220 | head -70
ls $D/resources/res/values 2>/dev/null | head; 
grep -n -A12 -E 'name="(picture_mode_values|picture_mode_choices|colortemp_choices)"' $D/resources/res/values/arrays.xml | head -60

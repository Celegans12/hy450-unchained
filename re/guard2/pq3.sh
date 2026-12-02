#!/bin/bash
D=~/ota-work/vapps/jadx/MagcubicOS
ls $D/resources | head; grep -rl 'picture_mode_values' $D/resources 2>/dev/null | head -3
T=~/ota-work/tree/july/vendor/etc/tvconfig
ls $T 2>/dev/null
grep -n -E '^\[|^[A-Za-z_]*[Nn]ame|^PictureMode|mode' $T/pq_picturemode.ini 2>/dev/null | head -40

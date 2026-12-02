#!/bin/bash
T=~/ota-work/tree/july/vendor/etc/tvconfig
sed -n 1,60p $T/pq_picturemode.ini; sed -n 100,125p $T/pq_picturemode.ini
head -40 $T/pq_colortemp.ini
grep -n -i -E 'colortemp|color_temp|enum|value' $T/pqcontrol_custom_setting.xml | head -20

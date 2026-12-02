#!/bin/bash
T=~/ota-work/re-display/vetc/etc/tvconfig
ls -la $T $T/panel_config; file $T/tvpq.db
for f in pq_picturemode.ini pq_factory_extern.ini pq_colortemp.ini pq_overscan_config.ini; do echo "=== $f"; sed 's/\r//' $T/$f | grep -v '^\s*$' | head -60; done
echo "=== pqcontrol_custom_setting.xml"; head -c 2500 $T/pqcontrol_custom_setting.xml
command -v sqlite3 && sqlite3 $T/tvpq.db '.tables'

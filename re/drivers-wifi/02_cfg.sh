#!/bin/bash
V=~/ota-work/julyx/vendor
cd $V/etc
for f in init/init.bluetooth.common.rc init/init.wlan.common.rc init/init.wireless.property.rc init/hwinfo.rc init/dom2reg.rc init/android.hardware.wifi@1.0-service-lazy.rc; do echo "===== $f"; cat $f; done
echo "===== modprobe/load in hw rc"; grep -nE "modprobe|load_modules|modules.load|exec .*insmod" init/hw/*.rc init/*.rc
for f in firmware/aic_userconfig.txt firmware/aic_userconfig_8800dc.txt firmware/aic_userconfig_8800d80.txt firmware/aic8800dc/aic_userconfig.txt wifi_board_config.ini bluetooth/aicbt.conf bluetooth/bt_vendor.conf; do echo "===== $f"; sed 's/\r$//' $f | grep -vE '^\s*$'; done
echo "===== diff userconfigs"; md5sum firmware/aic_userconfig*.txt firmware/aic8800*/*.txt
echo "===== etc/wifi"; ls -la wifi; for f in wifi/*; do [ -f "$f" ] && { echo "--- $f"; grep -vE '^\s*(#|$)' "$f" | head -60; }; done
echo "===== bin"; ls $V/bin $V/bin/hw 2>/dev/null | grep -iE "wifi|wl|bt|blue|dom2|hwinfo|aic|iw|wpa|hostapd"

#!/bin/bash
O=~/ota-work/wifibins; cd $O
echo "===== hwinfo.conf"; cat _etc_hwinfo.conf
for f in _bin_hw_wireless_hwinfo _lib_libwifi-hal.so _bin_dom2reg _lib_libbt-vendor.so; do echo "===== $f"; strings -n 4 $f | grep -vE "^(_Z|__|\.|lib.*\.so$)" | grep -vE "^[^a-zA-Z/%]" | head -200; done
echo "===== libwifi-hal-aic interesting"; strings -n 5 _lib_libwifi-hal-aic.so | grep -iE "DRIVER|priv|ioctl|cmd|country|/proc|/sys|module|insmod|\.ko|fw|power" | head -60
echo "===== libbt-aic"; strings -n 5 _lib_libbt-aic.so | grep -iE "/dev|/proc|/sys|lpm|fw|firmware|\.bin|version|baud|bdaddr|conf" | head -60

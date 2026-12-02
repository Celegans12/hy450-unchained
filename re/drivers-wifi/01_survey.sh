#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
V=~/ota-work/julyx/vendor
echo "== modules.load"; cat $M/modules.load
echo "== modules.softdep"; cat $M/modules.softdep
echo "== modinfo"
for k in 8188fu 8723du 88x2bs 88x2cu aic8800_bsp aic8800_fdrv aic8800_btlpm atbm602x_wifi_usb sprdwl_ng uwe5622_bsp_sdio sprdbt_tty xr819 xradio_btlpm rtk_btusb rtl_btlpm sunxi_rfkill wireless_switch; do
  echo "--- $k"; modinfo $M/$k.ko 2>/dev/null | grep -vE "^(alias|srcversion|intree|retpoline|name|vermagic)" ; modinfo -F alias $M/$k.ko | head -5; ls -l $M/$k.ko | awk '{print $5}'
done
echo "--- sunxi_addr"; modinfo ~/ota-work/fanmod/vb/x/lib/modules/sunxi_addr.ko
echo "== vendor tree"; ls $V; ls $V/etc/init $V/etc/firmware 2>/dev/null
find $V -iname "*wifi*" -o -iname "*wlan*" -o -iname "*bt*" -o -iname "*blue*" -o -iname "*aic*" | head -80
echo "== rc grep"; grep -rnE "insmod|wlan|wifi|bluetooth|aic|modprobe|wireless|btlpm|rfkill|addr" $V/etc/init/*.rc $V/etc/init/hw/*.rc 2>/dev/null | head -150
echo "== build.prop"; grep -iE "wlan|wifi|bt|blue|aic" $V/build.prop $V/default.prop $V/odm/etc/build.prop 2>/dev/null

#!/bin/bash
D=~/ota-work/dt/sunxi.dts
echo "===== DT wlan/bt/addr/btlpm/rfkill"; grep -nE "wlan|bt@|btlpm|addr_mgt|rfkill|wireless|sdc1|mmc@4021000|sdio|bluetooth" $D | head -40
for n in "wlan {" "wlan:" "bt {" "bt:" "btlpm" "addr_mgt" "sunxi-mmc@4021000" "mmc@4021000" "sdmmc@4021000"; do
  ln=$(grep -n "$n" $D | head -1 | cut -d: -f1); [ -n "$ln" ] && { echo "--- $n @ $ln"; sed -n "${ln},$((ln+30))p" $D | awk '/};/{print; exit} {print}'; }
done
echo "===== sunxi_addr strings"; A=~/ota-work/fanmod/vb/x/lib/modules/sunxi_addr.ko
strings -n 4 $A | grep -vE "^__|^\.|crc|ksym" | head -80
echo "--- syms"; arm-linux-gnueabi-nm $A | head -60
echo "===== kernel config"; grep -E "DEBUG_FS|CONFIG_SUNXI_ADDR|ADDR_MGT|CFG80211|MAC80211=|WEXT|REG_|RFKILL|CONFIG_BT=|BT_HCIUART|SUNXI_RFKILL|NL80211_TESTMODE|CFG80211_CERT|INTERNAL_REGDB|CRDA|PROC_FS=" <project>/re/kernel/july.config
echo "===== vmlinux addr_mgt?"; arm-linux-gnueabi-nm ~/ota-work/apctv/vmx/vmlinux 2>/dev/null | grep -iE "addr_mgt|get_custom_mac|sunxi_efuse_readn|sunxi_get_soc_chipid|sunxi_wlan_" | head -20

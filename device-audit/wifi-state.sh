#!/system/bin/sh
# Read-only: current Wi-Fi link, power-save state, driver params, SDIO bus mode.
dumpsys wifi | grep -m3 -E "mWifiInfo|Wi-Fi is"
dumpsys wifi | grep -oE "SSID: [^,]*|RSSI: -?[0-9]+|Link speed: [0-9]+Mbps|Tx Link speed: [0-9]+Mbps|Rx Link speed: [0-9]+Mbps|Frequency: [0-9]+MHz|Wi-Fi standard: [0-9]+" | sort -u | grep -v SSID
for p in ps_on dpsm use_80 nss he_on vht_on ht_on tx_lft; do echo "$p=$(cat /sys/module/aic8800_fdrv/parameters/$p 2>/dev/null) ($(stat -c %a /sys/module/aic8800_fdrv/parameters/$p 2>/dev/null))"; done
which iw; iw dev wlan0 get power_save 2>&1; iw dev wlan0 link 2>&1 | grep -E "freq|signal|bitrate"
echo "== SDIO host"; for h in /sys/kernel/debug/mmc1/ios /sys/kernel/debug/mmc*/ios; do [ -f $h ] && { echo $h; cat $h; }; done 2>/dev/null | head -20
dmesg | grep -iE "UHS_DDR50|SDIO Clock|aicbsp_sdio_probe.*clock" | tail -4

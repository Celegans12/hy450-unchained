#!/system/bin/sh
# HY450 debug builds: join a Wi-Fi network at boot so adb over Wi-Fi (port 5555) works without a picture or a
# remote. The network comes from /vendor/etc/hy450-wifi.conf, which is only built in when the developer has a
# local, unpublished device/magcubic/hy450-local/wifi.conf:
#   SSID_HEX=<the SSID's UTF-8 bytes in hex, e.g. for "home": 686f6d65>
#   PSK=<passphrase>
# Run from init.hy450.rc after sys.boot_completed=1; the log goes to /data/hy450/wifi.log (read back from the
# stick). Tries WPA2 (also joins WPA2/WPA3 mixed networks), then WPA3 only, then the network as hidden, and
# logs what the scan sees between the attempts, so a failure is explained by one run.
C=/vendor/etc/hy450-wifi.conf
L=/data/hy450/wifi.log
[ -r $C ] || exit 0
. $C
mkdir -p /data/hy450
exec >>$L 2>&1
echo "== $(date) hy450_wifi"

wlan_ip() { ip -4 -o addr show wlan0 2>/dev/null | sed -n 's/.* inet \([0-9.]*\).*/\1/p'; }

# wait for an address up to $1 seconds; report it and stop the script when there is one
wait_ip() {
  n=0
  while [ $n -lt $1 ]; do
    ip=$(wlan_ip)
    if [ -n "$ip" ]; then
      echo "$(date +%T) connected: wlan0 $ip (adb connect $ip:5555)"
      setprop vendor.hy450.wifi_ip "$ip"
      cmd wifi status
      exit 0
    fi
    n=$((n+2)); sleep 2
  done
  echo "$(date +%T) no address after $1 s"
}

report() {
  echo "-- $(date +%T) state: $1"
  cmd wifi status
  cmd wifi start-scan; sleep 6
  echo "-- scan results (our network is SSID_HEX=$SSID_HEX)"
  cmd wifi list-scan-results
  echo "-- saved networks"
  cmd wifi list-networks
  ip addr show wlan0
}

i=0
until cmd wifi set-wifi-enabled enabled; do
  i=$((i+1)); [ $i -ge 30 ] && { echo "wifi service not ready"; exit 1; }; sleep 2
done
# let the framework bring up the supplicant and finish a first scan
i=0
until cmd wifi status 2>/dev/null | grep -qi "wifi is enabled"; do
  i=$((i+1)); [ $i -ge 30 ] && { echo "wifi did not report enabled"; break; }; sleep 2
done
sleep 8
report "before connecting"

echo "== attempt 1: wpa2"
cmd wifi connect-network "$SSID_HEX" wpa2 "$PSK" -x
wait_ip 45
report "after wpa2"

echo "== attempt 2: wpa3"
cmd wifi connect-network "$SSID_HEX" wpa3 "$PSK" -x
wait_ip 45
report "after wpa3"

echo "== attempt 3: wpa2, hidden network"
cmd wifi connect-network "$SSID_HEX" wpa2 "$PSK" -x -h
wait_ip 45
report "after hidden"
echo "== gave up; supplicant/driver messages follow"
logcat -d -b main,system -s wpa_supplicant WifiHAL android.hardware.wifi WifiClientModeManager WifiNative WifiVendorHal SupplicantStaIfaceHal | tail -150

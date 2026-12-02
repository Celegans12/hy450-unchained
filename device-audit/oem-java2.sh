cd ~/ota-work
for k in sensor_calib ryx_gsensorinit.bin ryx_tpcampoints.bin hdmi_lang.txt bt_list.ini config.ini clear_white_list.ini; do
  echo "######## $k"
  grep -rln "\"/oem/$k\"" vapps/jadx julyx/fwjadx casting/jadx 2>/dev/null | head -3 | while read f; do
    echo "-- $f"
    grep -nE "\"/oem/$k\"" "$f" | head -2
    n=$(grep -nE "\"/oem/$k\"" "$f" | head -1 | cut -d: -f1)
    sed -n "$((n-3)),$((n+12))p" "$f" | grep -nE "Output|Writer|write|Input|Reader|read|exists|copy|delete|mkdir" | head -6
  done
done

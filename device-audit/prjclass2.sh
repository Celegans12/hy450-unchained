# Reads /sys/class/prj entries one by one. NEVER read bl_duty (crashes/reboots the device, 2026-12-01)
# or CameraGpio (I/O error).
for f in avdtemp batlevel blid dcstate fan2power fanid fanpolicy fanrunstatus gpios info lcdadc lcdtemp ledtemp mode name speedlevel; do
  v=$(cat /sys/class/prj/$f 2>&1 | head -c 400 | tr '\n' '|')
  echo "$f = $v"
done

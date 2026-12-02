# Reversible fan test: stays >= 60% duty (tach warning is at 1000 RPM). Restores 75 at the end.
orig=$(cat /sys/class/prj/speedlevel)
for d in 100 60 $orig; do
  echo $d > /sys/class/prj/speedlevel 2>&1
  sleep 6
  echo "set $d -> $(cat /sys/class/prj/info | tr '\n' ' ') cpu=$(cat /sys/class/thermal/thermal_zone0/temp)"
done
echo "restored speedlevel=$(cat /sys/class/prj/speedlevel)"

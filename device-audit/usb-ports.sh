#!/system/bin/sh
# Read-only: which USB buses/controllers exist and what is attached where.
for d in /sys/bus/usb/devices/*; do
  n=$(basename $d); p=$(cat $d/product 2>/dev/null); v=$(cat $d/idVendor 2>/dev/null); i=$(cat $d/idProduct 2>/dev/null)
  echo "$n -> $(readlink -f $d | sed 's#/sys/devices/##' | cut -d/ -f1-3)  $v:$i $p"
done
echo "== otg role"; cat /sys/devices/platform/soc@2900000/soc@2900000:usbc0@0/usb_host 2>/dev/null; ls /sys/devices/platform/soc@2900000/ | grep -iE "usb|otg|udc|ehci|ohci"
echo "== udc"; ls /sys/class/udc 2>/dev/null; getprop sys.usb.config; getprop sys.usb.state

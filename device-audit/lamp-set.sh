#!/system/bin/sh
# Set the MagcubicOS "Lamp" value (ge2d backlight "tv"), same path as PrjScreen.set_bright.
# usage: lamp-set.sh <0-100>   (stock value 100)
B=/sys/class/backlight/tv
echo "before: brightness=$(cat $B/brightness) actual=$(cat $B/actual_brightness)"
echo "$1" > $B/brightness
sleep 1
echo "after:  brightness=$(cat $B/brightness) actual=$(cat $B/actual_brightness)"
dmesg | tail -3

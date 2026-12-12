#!/system/bin/sh
# afbd-swap.sh <afbd.ko> [params]: swap the AFBD display driver live. Framework + composer stopped meanwhile.
K=$1; shift
L=/data/local/tmp/afbc/afbd-swap.log
exec > $L 2>&1
date
stop
setprop ctl.stop vendor.hwcomposer-3
sleep 3
for p in /proc/[0-9]*; do ls -la $p/fd 2>/dev/null | grep -q "/dev/dri" && echo "still open: $(basename $p) $(cat $p/comm)"; done
rmmod sun50i_h713_hdmirx && echo "hdmirx out"
rmmod sun50i_h713_afbd && echo "afbd out" || { echo "afbd rmmod failed"; lsmod; }
insmod $K "$@" && echo "afbd in: $K $*"
insmod /vendor/lib/modules/sun50i-h713-hdmirx.ko && echo "hdmirx in"
sleep 1
dmesg | grep -i -E "afbd|h713-afbd|drm" | tail -15
setprop ctl.start vendor.hwcomposer-3
sleep 2
start
echo started
lsmod | grep -E "afbd|hdmirx"

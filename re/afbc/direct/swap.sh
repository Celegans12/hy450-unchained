#!/system/bin/sh
# swap.sh <cedrus.ko> [param=value ...]: swap the cedrus module live (hantro companion reloaded too).
K=$1; shift
setprop ctl.stop vendor.media.c2.ffmpeg
sleep 1
rmmod hantro_vpu; rmmod sunxi_cedrus
insmod $K "$@" || { echo "insmod $K failed"; }
insmod /data/local/tmp/vf-hantro.ko
setprop ctl.start vendor.media.c2.ffmpeg
sleep 2
lsmod | grep -E "cedrus|hantro"
echo "afbc_ref=$(cat /sys/module/sunxi_cedrus/parameters/afbc_ref) afbc_cap=$(cat /sys/module/sunxi_cedrus/parameters/afbc_cap 2>/dev/null) afbc_check=$(cat /sys/module/sunxi_cedrus/parameters/afbc_check 2>/dev/null)"
echo "codec service: $(pidof android.hardware.media.c2-service-ffmpeg)"

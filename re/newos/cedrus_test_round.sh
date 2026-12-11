#!/system/bin/sh
# Cedrus test module round (2026-12-08): VE version line, FUNC_CTRL bit 10 A/B on H.264, DDR consistency A/B on HEVC.
# Restores the original module at the end. Run as root on the device.
ORIG=/vendor/lib/modules/sunxi-cedrus.ko; P=/sys/module/sunxi_cedrus/parameters; B=/data/local/tmp/codecbench; C=/data/local/tmp/clips
swap() { setprop ctl.stop vendor.media.c2.ffmpeg; sleep 2; rmmod sunxi_cedrus || { echo "rmmod failed"; lsof 2>/dev/null | grep video; exit 1; }; insmod $1 || exit 1; setprop ctl.start vendor.media.c2.ffmpeg; sleep 3; }
swap /data/local/tmp/sunxi-cedrus-test.ko
dmesg | grep -E "VE version" | tail -2
run() { echo "== $1 $2=$3"; echo $3 > $P/$2; for i in 1 2; do $B $C/$1 fast 10 | grep -o "fps=[0-9.]*"; done; $B $C/$1 check | grep HASH; }
run same_h264_1080p.mp4 avc_ctrl_bit10 0
run same_h264_1080p.mp4 avc_ctrl_bit10 1
run same_h264_1080p.mp4 avc_ctrl_bit10 0
run same_h264_1080p.mp4 avc_ctrl_bit10 1
echo 0 > $P/avc_ctrl_bit10
run hevc_1080p30.mp4 hevc_ddr_consistency 0
run hevc_1080p30.mp4 hevc_ddr_consistency 1
echo 0 > $P/hevc_ddr_consistency
dmesg | grep -i -E "cedrus|timed out|iommu" | tail -5
swap $ORIG
echo "restored: $(cat /sys/module/sunxi_cedrus/srcversion 2>/dev/null) $(dmesg | grep -c 'VE version')"
cat /sys/class/thermal/thermal_zone0/temp

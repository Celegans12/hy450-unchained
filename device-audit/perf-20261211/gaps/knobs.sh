#!/system/bin/sh
# A/B of stock's HEVC DDR-consistency bit and H.264 FUNC_CTRL bit 10 (2026-12-11), 600 MHz modules, live.
O=/data/local/tmp/knobs.txt; B=/data/local/tmp/codecbench; C=/data/local/tmp/clips; P=/sys/module/sunxi_cedrus/parameters
svc power stayon true
setprop ctl.stop vendor.media.c2.ffmpeg; sleep 2
rmmod hantro_vpu; rmmod sunxi_cedrus; insmod /data/local/tmp/vf-cedrus-knobs.ko; insmod /data/local/tmp/vf-hantro.ko
setprop ctl.start vendor.media.c2.ffmpeg; sleep 3
{ dmesg | grep -E "module clock|VE clock" | tail -2
run() { while [ $(cat /sys/class/thermal/thermal_zone0/temp) -gt 82000 ]; do sleep 3; done
  r=$($B $C/$1 fast 10 2>&1 | grep RESULT); echo "$1 ddr=$(cat $P/hevc_ddr_consistency) b10=$(cat $P/avc_ctrl_bit10): ${r#*fps=}"; }
for k in 1 2 3; do for v in N Y; do echo $v > $P/hevc_ddr_consistency; run hevc_1080p30.mp4; run same_hevc_2160p.mp4; done; done
echo N > $P/hevc_ddr_consistency
for k in 1 2 3; do for v in N Y; do echo $v > $P/avc_ctrl_bit10; run same_h264_1080p.mp4; run vp8_1080p30.webm; done; done
echo N > $P/avc_ctrl_bit10
echo "== hashes with both bits on"; echo Y > $P/hevc_ddr_consistency; echo Y > $P/avc_ctrl_bit10
for b in hevc_1080p30.mp4 hevc_2160p30.mp4 same_h264_1080p.mp4 h264_1080p30.mp4 vp8_1080p30.webm; do /data/local/tmp/inflight/codecbench $C/$b check > /data/local/tmp/h.txt 2>&1; echo "$b $(grep '^HASH' /data/local/tmp/h.txt)"; done
echo N > $P/hevc_ddr_consistency; echo N > $P/avc_ctrl_bit10
dmesg | grep -iE "timed out|watchdog|cedrus.*err" | tail -3; echo "== end"; } > $O 2>&1
svc power stayon false

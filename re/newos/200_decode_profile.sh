#!/bin/bash
# Where does our decode time go? (2026-12-07) Traces one codecbench "fast" run on the device with ftrace:
# v4l2 qbuf/dqbuf (FFmpeg -> cedrus and back) and the VE interrupt, then splits every frame into
#   engine busy  = OUTPUT qbuf (bitstream in, request queued) -> VE interrupt (decode done)
#   software gap = VE interrupt -> next OUTPUT qbuf (FFmpeg/Codec2/C2 framework on the CPU)
# If the engine is busy most of the time, the gap to stock is in the hardware setup (cedrus registers, output
# format); if the gap dominates, it is our software path (no pipelining, parsing, syscalls).
#   200_decode_profile.sh <clip on the device> [seconds]     (Git Bash + Windows adb; root via su)
# Output: device-audit/decode-profile-<time>/ (raw trace + summary). Changes only tracing settings (reset after).
export MSYS_NO_PATHCONV=1
D=<projector-ip>:5555; A="adb -s $D"
adb connect $D >/dev/null 2>&1
CLIP=${1:?clip path on the device}; SECS=${2:-10}
O=<project>/device-audit/decode-profile-$(date +%Y%m%d-%H%M%S); mkdir -p $O
T=/sys/kernel/tracing
$A shell "su 0 sh -c '
echo 0 > $T/tracing_on; echo > $T/trace; echo 16384 > $T/buffer_size_kb
for e in v4l2/v4l2_qbuf v4l2/v4l2_dqbuf vb2/vb2_buf_queue vb2/vb2_buf_done irq/irq_handler_entry irq/irq_handler_exit; do echo 1 > $T/events/\$e/enable; done
echo 1 > $T/tracing_on
/data/local/tmp/codecbench $CLIP fast $SECS > /data/local/tmp/prof_result.txt 2>&1
echo 0 > $T/tracing_on
for e in v4l2/v4l2_qbuf v4l2/v4l2_dqbuf vb2/vb2_buf_queue vb2/vb2_buf_done irq/irq_handler_entry irq/irq_handler_exit; do echo 0 > $T/events/\$e/enable; done
cat $T/trace > /data/local/tmp/prof_trace.txt; echo > $T/trace; echo 1408 > $T/buffer_size_kb
grep -i -E \"cedrus|ve|video\" /proc/interrupts > /data/local/tmp/prof_irqs.txt
'"
$A pull /data/local/tmp/prof_trace.txt $O/ >/dev/null
$A pull /data/local/tmp/prof_result.txt $O/ >/dev/null
$A pull /data/local/tmp/prof_irqs.txt $O/ >/dev/null
cat $O/prof_result.txt $O/prof_irqs.txt
python3 <project>/re/newos/200_decode_profile.py $O/prof_trace.txt | tee $O/summary.txt

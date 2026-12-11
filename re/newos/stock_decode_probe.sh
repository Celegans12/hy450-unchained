#!/system/bin/sh
# On STOCK (root via su): one codecbench32 fast run with the VE interrupt count, the media.codec CPU time
# and an irq + sched trace of the run (2026-12-07, decode-gap research). Read-only except tracing settings.
#   sh stock_decode_probe.sh <clip> [seconds]
CLIP=$1; SECS=${2:-10}; T=/sys/kernel/tracing; cd /data/local/tmp
P=$(pidof media.codec)
cpu() { awk '{print $14+$15}' /proc/$P/stat; }
irq() { grep -E "cedar|ve" /proc/interrupts | tr -s ' ' | tr '\n' ';'; }
echo 0 > $T/tracing_on; echo > $T/trace; echo 16384 > $T/buffer_size_kb
echo 1 > $T/events/irq/irq_handler_entry/enable
echo 1 > $T/events/sched/sched_switch/enable
I1=$(irq); C1=$(cpu); S1=$(date +%s%N)
echo 1 > $T/tracing_on
./codecbench32 clips/$CLIP fast $SECS 2>&1 | grep RESULT
echo 0 > $T/tracing_on
S2=$(date +%s%N); C2=$(cpu); I2=$(irq)
echo 0 > $T/events/irq/irq_handler_entry/enable; echo 0 > $T/events/sched/sched_switch/enable
cat $T/trace > /data/local/tmp/stock_trace.txt; echo > $T/trace; echo 1408 > $T/buffer_size_kb
echo "irq before: $I1"; echo "irq after:  $I2"
echo "media.codec cpu ticks: $((C2-C1)) in $(( (S2-S1)/10000000 )) ticks wall (100 Hz)"
echo "trace lines: $(wc -l < /data/local/tmp/stock_trace.txt)"
grep -o "name=[^ ]*" /data/local/tmp/stock_trace.txt | sort | uniq -c | sort -rn | head -8
# threads of media.codec that ran most (sched_switch prev_comm), a hint of the decode pipeline
grep sched_switch /data/local/tmp/stock_trace.txt | grep -o "prev_comm=[^ ]* prev_pid=[0-9]*" | sort | uniq -c | sort -rn | head -12

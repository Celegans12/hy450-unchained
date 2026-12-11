#!/usr/bin/env python3
# Split stock's per-frame decode time from a sched_switch + irq trace (stock_decode_probe.sh):
# the "decode" thread runs after each VE (cedar_dev) interrupt, then sleeps until the next one.
#   run  = decode thread on CPU (software: parse, set up registers, start the VE)
#   wait = from its last sleep to the next VE interrupt (hardware decoding, nothing else to do)
import re, sys, statistics
L = re.compile(r'^\s*(.+?)-(\d+)\s+\[(\d+)\]\s+\S+\s+([\d.]+):\s+(\w+):\s+(.*)$')
tid = sys.argv[2] if len(sys.argv) > 2 else None
ev = []
for l in open(sys.argv[1], errors='replace'):
    m = L.match(l)
    if m: ev.append((float(m.group(4)), m.group(5), m.group(6)))
if tid is None:
    for t, e, r in ev:
        if e == 'sched_switch' and 'next_comm=decode ' in r:
            tid = re.search(r'next_pid=(\d+)', r).group(1); break
print("decode thread", tid)
irqs = [t for t, e, r in ev if e == 'irq_handler_entry' and 'cedar_dev' in r]
on, run, runs, sleeps = None, 0.0, [], []
# per interval between consecutive VE irqs: total decode-thread CPU time, and time from its last sleep to the irq
k = 0; last_sleep = None; acc = 0.0
per = []
for t, e, r in ev:
    while k < len(irqs) and irqs[k] <= t:
        if k > 0 and last_sleep is not None:
            per.append((acc * 1000, (irqs[k] - last_sleep) * 1000, (irqs[k] - irqs[k-1]) * 1000))
        acc = 0.0; k += 1
    if e != 'sched_switch': continue
    if f'next_pid={tid} ' in r + ' ': on = t
    if f'prev_pid={tid} ' in r:
        if on is not None: acc += t - on; on = None
        last_sleep = t
if not per: sys.exit("nothing matched")
cpu = [p[0] for p in per]; wait = [p[1] for p in per]; period = [p[2] for p in per]
print(f"frames {len(per)}: VE irq period median {statistics.median(period):.2f} ms (= {1000/statistics.median(period):.0f} fps)")
print(f"decode thread CPU per frame: median {statistics.median(cpu):.2f} ms, mean {statistics.mean(cpu):.2f}")
print(f"last sleep -> VE irq (engine-only time at the end): median {statistics.median(wait):.2f} ms, mean {statistics.mean(wait):.2f}")

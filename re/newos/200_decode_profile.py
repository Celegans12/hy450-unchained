#!/usr/bin/env python3
# Summarise a 200_decode_profile.sh trace: per frame, engine busy (OUTPUT qbuf -> VE irq) and software gap
# (VE irq -> next OUTPUT qbuf). The VE irq is the one whose handler name contains "cedrus" (or the busiest
# irq between qbufs if the name differs). v4l2_qbuf lines carry "type = V4L2_BUF_TYPE_VIDEO_OUTPUT..." for the
# bitstream queue.
import re, sys, statistics

LINE = re.compile(r'^\s*(\S+)-(\d+)\s+\[\d+\]\s+\S*\s+([\d.]+):\s+(\w+):\s+(.*)$')
events = []
for l in open(sys.argv[1], errors='replace'):
    m = LINE.match(l)
    if m:
        events.append((float(m.group(3)), m.group(4), m.group(5), m.group(1)))
if not events:
    sys.exit("no events in the trace")

irq_names = {}
for t, ev, rest, comm in events:
    if ev == 'irq_handler_entry':
        n = re.search(r'name=(\S+)', rest)
        if n:
            irq_names[n.group(1)] = irq_names.get(n.group(1), 0) + 1
ve = [n for n in irq_names if 'cedrus' in n.lower() or 'video-codec' in n.lower() or n.lower().startswith('ve')]
print("irq handlers seen:", dict(sorted(irq_names.items(), key=lambda x: -x[1])[:8]))
if not ve:
    sys.exit("no cedrus/VE irq found - check prof_irqs.txt for the handler name")
ve = ve[0]
print("VE irq:", ve)

qin = [t for t, ev, rest, c in events if ev == 'v4l2_qbuf' and 'VIDEO_OUTPUT' in rest]
irqs = [t for t, ev, rest, c in events if ev == 'irq_handler_entry' and ('name=' + ve) in rest]
busy, gap = [], []
# pair every VE interrupt with the last bitstream submission before it (engine time), and with the first
# submission after it (software gap until the engine gets work again)
import bisect
for k, done in enumerate(irqs):
    i = bisect.bisect_right(qin, done) - 1
    if i < 0:
        continue
    busy.append((done - qin[i]) * 1000)
    if i + 1 < len(qin):
        gap.append((qin[i + 1] - done) * 1000)
span = (events[-1][0] - events[0][0])
print(f"frames (bitstream qbufs): {len(qin)}, VE irqs: {len(irqs)}, trace span {span:.2f} s")
if busy:
    print(f"engine busy per frame:  median {statistics.median(busy):.2f} ms  mean {statistics.mean(busy):.2f} ms")
if gap:
    print(f"software gap per frame: median {statistics.median(gap):.2f} ms  mean {statistics.mean(gap):.2f} ms")
if busy and gap:
    b, g = statistics.mean(busy), statistics.mean(gap)
    print(f"engine share of the frame time: {100 * b / (b + g):.0f} %  -> engine-only ceiling ~{1000 / b:.0f} fps, "
          f"now ~{1000 / (b + g):.0f} fps")

# Pipelined view (2026-12-08, frames in flight): with requests queued ahead, "OUTPUT qbuf -> irq" includes
# queueing time. The engine starts a request at max(its submission, the previous interrupt); submission =
# the CAPTURE qbuf that follows the OUTPUT qbuf (the request is queued right after it).
qcap = [t for t, ev, rest, c in events if ev == 'v4l2_qbuf' and 'VIDEO_CAPTURE' in rest]
sub = []
for t in qin:
    j = bisect.bisect_left(qcap, t)
    sub.append(qcap[j] if j < len(qcap) and qcap[j] - t < 0.005 else t)
run, idle = [], []
# FIFO: each VE interrupt completes the oldest outstanding request submitted before it
outstanding, k_sub, prev = [], 0, None
for done in irqs:
    while k_sub < len(sub) and sub[k_sub] <= done:
        outstanding.append(sub[k_sub]); k_sub += 1
    if not outstanding:
        prev = done
        continue
    s = outstanding.pop(0)
    if prev is not None:
        start = max(s, prev)
        run.append((done - start) * 1000)
        idle.append(max(0.0, s - prev) * 1000)
    prev = done
if run:
    r, d = statistics.mean(run), statistics.mean(idle)
    print(f"pipelined: engine run per frame median {statistics.median(run):.2f} ms mean {r:.2f} ms, "
          f"engine idle per frame median {statistics.median(idle):.2f} ms mean {d:.2f} ms, "
          f"engine busy {100 * r / (r + d):.0f} %")

# Exact engine accounting (needs the vb2 buf_queue/buf_done events, 200_decode_profile.sh since 2026-12-08):
# one job per OUTPUT (bitstream) buffer; it can start once the driver has it (buf_queue at request queue) and
# the previous job is done (buf_done of the previous OUTPUT buffer).
def vb2type(rest):
    m = re.search(r"type = (\d+)", rest)
    return int(m.group(1)) if m else -1
OUT_TYPES = (2, 10)  # V4L2_BUF_TYPE_VIDEO_OUTPUT(_MPLANE)
oq = [t for t, ev, rest, c in events if ev == 'vb2_buf_queue' and vb2type(rest) in OUT_TYPES]
od = [t for t, ev, rest, c in events if ev == 'vb2_buf_done' and vb2type(rest) in OUT_TYPES]
if oq and od:
    run2, idle2 = [], []
    n = min(len(oq), len(od))
    for i in range(1, n):
        start = max(oq[i], od[i - 1])
        run2.append((od[i] - start) * 1000)
        idle2.append(max(0.0, oq[i] - od[i - 1]) * 1000)
    r, d = statistics.mean(run2), statistics.mean(idle2)
    print(f"exact: jobs {n}, engine run per job median {statistics.median(run2):.2f} ms mean {r:.2f} ms, "
          f"idle before a job median {statistics.median(idle2):.2f} ms mean {d:.2f} ms, engine busy {100 * r / (r + d):.0f} %, "
          f"engine-only ceiling ~{1000 / r:.0f} jobs/s")

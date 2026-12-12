# HY450 Android 17: smoothness and snappiness audit (offline, 2026-12-12)

**Correction 2026-12-12 02:00 (measured on the device):** item 1 does not apply. LIRC_GET_REC_TIMEOUT on /dev/lirc0 reads
**16393 us**: sunxi-cir's max_timeout is ITHR 255 at this chip's IR clock (sunxi-cir.c:390), so the 125 ms default is
clamped to 16.4 ms. The remote has no 105/210 ms protocol delay. Tool: mods/android-hy450/tools/irtimeout.
KPTI (item 10): /sys/devices/system/cpu/vulnerabilities/meltdown = Not affected -> nothing to do.

Offline audit by a helper; nothing tried on the device yet. Evidence from browse.pftrace (330 s), lag.pftrace, kernel tree
ecfeb92b, ~/aosp17 and mods/android-hy450. Query scripts: scratchpad `sm/` (a/b/c/d1-d4/e1-e2 .sql, run.sh, run2.sh).

## Ranked list
| # | Item | Layer | Evidence | Expected effect | Risk | Live-testable |
|---|---|---|---|---|---|---|
| 1 | **IR receive timeout 125 -> 20 ms** | kernel rc-core / sunxi-cir | NEC key-down only at the end of the trailer space = 125 ms idle timeout; key-up timeout + 110 ms later | -105 ms every key, -210 ms OK/Enter (fire on key-up), ~2 fewer overshoot steps after a held arrow | low | yes (LIRC ioctl) |
| 2 | **No CPU voltage see-saw during interaction** (Power HAL holds 1512 MHz; background uclamp.max 50) | Power HAL, init | sugov:0 in D 55.7 of 330 s; 3,276 full 480<->1512 swings at 8-10 ms; rate limit 12.37 ms; each change parks all cores on 24 MHz during PLL relock | first frame after a press at full clock (not ~20 ms at 480), no switch stalls in a burst | low; watch heat | upper bound by hand |
| 3 | No regulator wait on voltage *decreases* (pwm-regulator set_voltage_time) | kernel | regulator core sleeps abs(delta)/25 uV/us on down-steps too; up-requests queue behind | halves sugov sleep | low | test boot |
| 4 | `debug.hwui.app_memory_policy=default` | prop | low_ram -> purgeScratchOnly=false: hidden launcher drops 25 MB textures + 17 MB render targets | faster Home/app return | low (+20-45 MB GPU mem) | yes |
| 5 | SF work durations instead of 1 ms phase offsets | SF props | SF gets 15.7 ms for a 1-3 ms DEVICE commit | ~-7.4 ms per frame | low-med (keystone) | yes, framework restart |
| 6 | swappiness 60 -> 100, page-cluster 3 -> 0 | init | kernel defaults; 61k major faults first 7 min | fewer refaults on app switch | low | yes |
| 7 | dex2oat cpu-set/threads | ART props | none set: artd uses all 4 cores | no compile storms during use | low | yes |
| 8 | Animation scales 0.5 | Settings | 1.0 now | transitions ~2x faster | taste (ask user) | yes |
| 9 | Skia Vulkan experiment | HWUI | launcher RenderThread 13 s CPU, Drawing avg 11 ms max 156 | lower driver overhead if Mali Vulkan holds | med-high | yes |
| 10 | Check KPTI (KASLR forces it on arm64) | cmdline | RANDOMIZE_BASE=y | a few % syscalls/binder if on | low | check |
| 11 | Buffer count (min_acquired_buffers=2) | SF | 1,380 launcher "Buffer Stuffing" frames, dequeueBuffer up to 52 ms | decide on key->present | - | reboot per setting |
| 12 | VA_BITS 52 -> 39; DMABUF_SYSFS_STATS off | kernel config | folded 5-level tables; kobject per dma-buf | small | low | kernel build |
| 13 | Checks: audio HAL CPU (out_0 9.1 s, writer 2.0 s in browse; flinger_standbytime_ms=MAX?), IRQ spread, HWUI shader cache, unbound kworker D ~40 s | - | - | - | - | - |

## 1. IR timeout
sunxi-cir.c:388 timeout = IR_DEFAULT_TIMEOUT (125 ms), also programmed into ITHR. ir_raw_event_store_with_filter passes the
trailer space only at a level change or the timeout; NEC reports in STATE_TRAILER_SPACE -> tap reported ~67.5 + 125 ms after
press start; key-up timeout + repeat_period(110) later (rc-main.c:859). Android fires DPAD_CENTER/ENTER on ACTION_UP (~430 ms of
protocol for OK). Android does its own key repeat -> held arrow overshoots ~4-5 steps. 20 ms: NEC's longest in-frame space is
4.5 ms; repeats still inside the 130 ms key-up window; ITHR steps 1.024 ms -> 20480 us. Expected key-down ~88 ms (-105), OK
~218 ms (-210), overshoot 4.7 -> 2.6. Rollback 125000.
Live tool (NDK build like codecbench; check `ls /sys/class/rc/rc0 | grep lirc; ls -l /dev/lirc*` first):
```c
#include <fcntl.h>
#include <linux/lirc.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <unistd.h>
int main(int argc, char **argv) {
    const char *dev = argc > 2 ? argv[2] : "/dev/lirc0";
    unsigned int us = argc > 1 ? strtoul(argv[1], NULL, 0) : 20000, cur = 0;
    int fd = open(dev, O_RDONLY | O_CLOEXEC);
    if (fd < 0) { perror(dev); return 1; }
    if (ioctl(fd, LIRC_GET_REC_TIMEOUT, &cur) == 0) printf("timeout was %u us\n", cur);
    if (ioctl(fd, LIRC_SET_REC_TIMEOUT, &us) != 0) { perror("LIRC_SET_REC_TIMEOUT"); return 1; }
    if (ioctl(fd, LIRC_GET_REC_TIMEOUT, &cur) == 0) printf("timeout now %u us\n", cur);
    close(fd); return 0;
}
```
Permanent: (a) vendor cc_binary from `on boot` (own SELinux domain under enforcing), or (b) kernel patch: sunxi_ir_probe reads
DT `linux,rc-timeout-us`, hy450 dts sets <20000> on &r_ir. Later option: NEC-specific key-up ~20+45 ms (-65 ms more; risk of a
spurious up/down when a repeat is late). Measure with the real remote (injected keys skip IR): getevent -lt down->up gap
(~236-240 -> ~130-135 ms), perfetto irq + input eventTimeNano (~190 -> 90 ms), camera rig, held-RIGHT overshoot count.

## 2. CPU voltage see-saw
regulator-ramp-delay = <25> (hy450.dts:272); OPPs 480-1008 @0.90, 1104 @0.94, 1200 @0.96, 1320 @1.00, 1416 @1.06, 1512 @1.10 V
-> 0.90<->1.10 V sleeps 8 ms both ways. 8,631 changes in 330 s (26/s), 480->1512 1,663, 1512->480 1,613; residency 115 s
@1512, 56 s @480. sugov:0 D 19,869x, 55.7 s, avg 2.8 ms, max 10.1 (10 ms x2,240, 9 x915, 8 x1,044). Derived rate limit
(244 + 8,000 us) x1.5 = 12,366 us (cpufreq.c:545); change gaps peak at 12.38 ms. PLL_CPUX change parks all 4 cores on 24 MHz
via ccu_mux_notifier_cb during relock (ccu-sun50i-h713.c:1379, 100 us lock polls). Long launcher frames are full-clock CPU
work; DVFS costs the start after idle (up to 12.4 ms window + 10 ms ramp at 480). Current boost 1200 MHz/150 ms (LAUNCH 1320)
ramps twice.
Change: power/Booster.h kInteractionKhz = kLaunchKhz = 1512000, kDefaultInteraction{1500}; Power.cpp setBoost cap
min(d, 1000 ms) -> 2000 ms; init.hy450.rc boot_completed: background and system-background cpu.uclamp.max 50 (~945 -> 1008 MHz
@0.90 V). Measure: scaling_min_freq 1512000 upper bound; stats/total_trans + trans_table, sugov D s, 10 min idle temp.
2b (high risk, only if needed): faster declared ramp 100 uV/us as DT test boot + soak + HEVC10 hang test.

## 3. No wait on voltage decreases
OPP core lowers clock before voltage. Patch pwm-regulator.c, opt-in DT bool `hy450,no-fall-delay` on reg_vdd_cpu:
```c
static int pwm_regulator_set_voltage_time(struct regulator_dev *rdev, int old_uV, int new_uV)
{
	unsigned int ramp = rdev->constraints->ramp_delay;
	if (new_uV <= old_uV || !ramp)
		return 0;
	return DIV_ROUND_UP(new_uV - old_uV, ramp);
}
```
(second copy of the continuous ops struct when the property is set; core.c:3759 uses ops->set_voltage_time; cpufreq latency
unchanged). Then A/B schedutil rate_limit_us = 4000. Measure: test boot, sugov D histogram, freeze load 10 min.

## 4. HWUI memory policy
MemoryPolicy.cpp:36-38, 66; gfxinfo 12 slow bitmap uploads, syncFrameState max 58 ms, Home return 123-179 ms.
debug.hwui.app_memory_policy (Properties.h:228): default/lowram/extremelowram. Other low_ram effects are minor (no system_server
GPU windows, no activity snapshots, low-res task snapshots, ART -XX:LowMemoryMode, lower broadcast parallelism): keep low_ram.
Ship: device.mk PRODUCT_VENDOR_PROPERTIES debug.hwui.app_memory_policy=default. Measure: 10x Home<->YouTube.

## 5. SurfaceFlinger durations
Defaults (VsyncConfiguration.cpp:89-90) app/SF +1 ms phase -> app wake to scan-out ~32.3 ms; DEVICE composition needs 1-3 ms
(REThreaded::drawLayers 230x, avg 2.7, max 33). debug.sf.use_phase_offsets_as_durations=1; late app 16600000 / sf 8300000;
early + earlyGl app 16600000 / sf 12500000; with keystone (GPU warp) raise late sf to ~12 ms if SF misses. ~24.9 ms (-7.4).

## 6-8
swappiness 100 + page-cluster 0 (init.hy450.rc on boot). dex2oat: background cpu-set 0,1 threads 2; dex2oat cpu-set 0,1,2
threads 3; restore/boot 0,1,2,3 (artd.cc:2204-2220). Animation scales 0.5 via hy450_defaults.sh once per userdata - ask user.

## 9-13
skiavk: setprop debug.hwui.renderer skiavk + force-stop; confirm "Pipeline=Skia (Vulkan)"; keep a prop until it survives a day.
KPTI: cat /sys/devices/system/cpu/vulnerabilities/meltdown; dmesg | grep -iE "kpti|kaslr"; if PTI, test nokaslr/kpti=0.
Kernel config next build: ARM64_VA_BITS_39, DMABUF_SYSFS_STATS off. Keep: HZ=250, PREEMPT, no lockdep/KASAN/kmemleak/function
tracer, SLUB_DEBUG inactive, INIT_STACK_ALL_ZERO, CFI/SCS, CE crypto, THP madvise, MGLRU, PSI.

## Checked and left alone
cpuidle (89 % WFI, 11 % 59 us exit), thermal trips, GPU 696 always_on (p50 7-8, p99 17 ms), storage (launcher main 0.5 s D),
priorities (SF/input RT, launcher -10), HW paths (zero-copy video; HW decode except MPEG-4; CE crypto; NEON Skia/libyuv), AFBD
single RGB plane (2nd UI layer -> GPU), GC concurrent, boot profiles applied, compilation states.

## Measurement plan (one device round)
Prep: bootlog, svc power stayon true (undo), 10 min after boot, no screenshots during traces (old traces: screencap 33 s CPU,
traced_probes 14 s, dmesg/logcat ~15 s). Perfetto: RING_BUFFER 64 MB + 4 MB, flush 5000, write 2500, 90 s; ftrace sched_switch/
waking/blocked_reason, cpu_frequency/idle, regulator set_voltage(+complete), irq entry/exit, vmscan direct reclaim, thermal;
atrace input view gfx am wm dalvik binder_driver hal, apps *; frametimeline + inputevent; process_stats scan on start;
sys_stats pgmajfault/pswpin/cpufreq 1 s.
Key->present SQL:
```sql
with d as (select sl.ts, p.upid, p.name pname,
  cast(substr(sl.name, instr(sl.name,'eventTimeNano=')+14, instr(substr(sl.name, instr(sl.name,'eventTimeNano=')+14),' ')-1) as int) ev
  from slice sl join thread_track tt on sl.track_id=tt.id join thread t using(utid) join process p using(upid)
  where sl.name like 'deliverInputEvent%'),
dn as (select * from d where ev in (select min(ev) from d group by cast(ev/50e6 as int))),
k as (select dn.*, (select min(a.ts+a.dur) from actual_frame_timeline_slice a where a.upid=dn.upid and a.ts>=dn.ts) present from dn)
select pname, count(*) n, round(avg((present-ev)/1e6),1) avg_ms from k where present is not null and present-ev<1e9 group by pname;
```
(or INCLUDE PERFETTO MODULE android.input; end_to_end_latency_dur; drop no-op presses.)
DVFS SQL: `select t.state, count(*), round(sum(t.dur)/1e9,1), round(max(t.dur)/1e6,1) from thread_state t join thread th
using(utid) where th.name='sugov:0' group by 1;`
Steps (90 s trace with keys.sh/browse.sh, bench.sh <label>, gfxinfo each): 1 baseline; 2 IR 20 ms + real-remote getevent;
3 min_freq 1512000 (+10 min idle temp), then uclamp.max 50; 4 swappiness/page-cluster + app-switch loop; 5 HWUI policy + Home
round trips; 6 dex2oat props during forced compile; 7 SF durations (restart), keystone off/on; 8 optional skiavk; 9 reads 10/13.
Later test boots: item 3 (+rate_limit 4000), 12, 11. Report: key->present p50/p90 (launcher, Settings), tab-switch janky/p90/p99,
cold/warm/Home start, sugov D s/min + transitions/s, 10-min idle temp, MemAvailable + lmkd kills after the loop.

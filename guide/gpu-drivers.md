# GPU drivers: from Mali r20p0 to Panfrost

The HY450 has an Arm Mali-G31 GPU, and the vendor shipped it with a 2019 driver that has a long list of
publicly exploited security bugs. This page is the whole GPU story: replacing the kernel driver on stock
Android, the version handshake that decides which drivers can talk to each other, our search of the internet
for a 64-bit Mali-G31 Android driver, porting Arm's kernel driver to Linux 6.18, building Mesa's open Panfrost
driver for Android 17, and the graphics memory allocator (gralloc) that has to sit under all of it.

## Contents

- [The hardware and the stock stack](#the-hardware-and-the-stock-stack)
- [Two halves of a Mali driver](#two-halves-of-a-mali-driver)
- [The stock driver's security bugs](#the-stock-drivers-security-bugs)
- [The version handshake](#the-version-handshake)
- [Mali r38p2 on the stock kernel](#mali-r38p2-on-the-stock-kernel)
- [Why the stock blob can't come along to Android 17](#why-the-stock-blob-cant-come-along-to-android-17)
- [The hunt for a 64-bit Mali-G31 Android blob](#the-hunt-for-a-64-bit-mali-g31-android-blob)
- [Kernel half on Linux 6.18: r47p0 and g29p1](#kernel-half-on-linux-618-r47p0-and-g29p1)
- [CVE status of the new kernel drivers](#cve-status-of-the-new-kernel-drivers)
- [Do the security fixes cost performance?](#do-the-security-fixes-cost-performance)
- [g29p1 versus r47p0](#g29p1-versus-r47p0)
- [Mesa 26.3.1 Panfrost for Android 17](#mesa-2631-panfrost-for-android-17)
- [Panfrost versus the closed driver](#panfrost-versus-the-closed-driver)
- [Gralloc: mapper 5 and a mapper 4 adapter](#gralloc-mapper-5-and-a-mapper-4-adapter)
- [Where it all stands](#where-it-all-stands)
- [Raw notes and sources](#raw-notes-and-sources)

## The hardware and the stock stack

| Item | Value on our HY450 |
|---|---|
| GPU | Mali-G31 MP1 (one shader core, core mask `0x1`), Bifrost architecture v7 (the driver reports arch 7.0.9, r0p0) |
| Clock | fixed **700 MHz** (the PLL reads 696 MHz), at a fixed 0.96 V |
| Speed bin | `0x000a0040`; usable OPPs 174 / 232 / 348 / 700 MHz (150/200/300/600 rejected for this bin) |
| DVFS | off (`dvfs_status = 0` in the device tree) |
| Thermal | the GPU zone has no trips of its own, and with DVFS off the stock driver registers no devfreq or cooling device, so in practice the GPU is never throttled |
| Kernel driver | `mali_kbase.ko` **r20p0-01rel0** (2019), loaded from `/vendor/lib/modules` at `post-fs` |
| Userspace driver | `libGLES_mali.so` r20p0-01rel0, **32-bit only**, 12.8 MB |
| APIs | OpenGL ES 3.2 + Android Extension Pack, GLES 1.1; no Vulkan driver on the device, no OpenCL |
| Allocator | Arm-based `gralloc.ares.so` (ION, `/dev/sunxi_drm_heap`, AFBC) |
| Device node | `/dev/mali0`, mode **0666**: every installed app can reach the kernel driver |

The GPU spends almost all of its time switched off. With runtime power management (100 ms autosuspend), we
measured it active for 260 ms and suspended for 30,272 ms in 30 seconds on the idle home screen. That is why
we never bothered with GPU frequency scaling on stock: it would only lower the clock under load, which is when
you want full speed, and PLL changes at runtime are a known hang cause on this chip family.

## Two halves of a Mali driver

Arm's driver for Mali comes in two pieces that must agree with each other:

- **kbase**, the kernel module (`mali_kbase.ko`). GPL-2.0, source published by Arm. It manages GPU memory,
  job submission, power and interrupts. It exposes `/dev/mali0` with a set of ioctls.
- **The "blob"**, the userspace driver (`libGLES_mali.so`, sometimes with Vulkan and OpenCL inside). Closed
  source, distributed only to licensees, who then ship it inside device firmware. It contains the shader
  compiler and the whole OpenGL ES implementation.

Arm versions them together: `r20p0`, `r38p2`, `r47p0` for Arm's own releases; Rockchip's builds use a `g`
prefix (`g15p0`, `g29p1`). A blob from one release generally works with a kbase from a nearby release, and
the rules for "nearby" are the version handshake below.

The open alternative is **Panfrost**: a kernel driver in mainline Linux plus a userspace driver in Mesa. It
does not use kbase or `/dev/mali0` at all.

## The stock driver's security bugs

We checked the stock r20p0 kernel module by disassembly for the fixes Arm later published. None are there.

| CVE | Exploited in the wild (CISA KEV) | Fixed upstream in | Present in stock r20p0? |
|---|---|---|---|
| CVE-2021-28663 | yes | r29p0 | not fixed (confirmed in code) |
| CVE-2021-28664 | yes | r30p0 | not fixed (confirmed in code) |
| CVE-2021-29256 | yes | r30p0 | unclear |
| CVE-2022-22706 | yes | r36p0 | not fixed (confirmed in code) |
| CVE-2022-36449 | no | r38p1 | not fixed (inferred) |
| CVE-2022-38181 | yes | r40p0 | not fixed (confirmed in code) |
| CVE-2022-46395 | no | r42p0 | not fixed (inferred) |
| CVE-2023-26083 | yes | r43p0 | not fixed (confirmed in code) |
| CVE-2023-4211 | yes | r43p0 | not fixed (confirmed in code) |
| CVE-2023-6241 | no | affects r11-r25 | likely affected |

With `/dev/mali0` open to everyone, any app could try these. Nobody ever published backports for this branch
that we could find (we looked in Amlogic, MediaTek, Samsung, LineageOS and ChromeOS kernels).

## The version handshake

The very first ioctl a Mali blob sends is `VERSION_CHECK`, carrying its "UK" (user/kernel interface) version
as `{major, minor}`. The rules, read from both the blob's code and kbase's source:

- **major must be equal.** Every Bifrost driver we looked at uses major **11**.
- The kernel answers with `min(client minor, kernel minor)`.
- **The blob rejects a kernel whose minor is lower than its own.** A newer kernel is fine; an older one is not.

So "can blob X run on kernel Y?" starts with "is Y's minor at least X's?". It doesn't end there: ioctls can
disappear even while the minor goes up (more on that below), and minors are not even monotonic across Arm's
release branches.

All values below were read from code or headers, not from release notes:

| Driver | Kind | UK version | Where we read it |
|---|---|---|---|
| r20p0 (stock, also the Allwinner H616/H618 build) | blob and kbase | **11.17** | blob disassembly (sends `0x0011000b`), stock module |
| r25p0 | kbase | 11.21 | LineageOS Amlogic kernel tree |
| r32p1 | kbase | 11.31 | same |
| r37p0, r38p1 | kbase | 11.35 | same |
| **r38p2** | kbase | **11.38** | Nest mirror source, and our running driver's log on the device |
| r42p0 | kbase | 11.37 | LineageOS Amlogic tree |
| r43p0 | kbase | 11.38 | same |
| **r44p0** (Amlogic, 64-bit) | blob requests | **11.39** | blob disassembly |
| **g15p0** (Rockchip RK3326, 64-bit) | blob requests | **11.36** | blob disassembly |
| **r47p0** | kbase | **11.42** | Nest mirror and LineageOS source |
| **g29p1** (Rockchip `develop-6.1`/`6.12`) | kbase | **11.46** | Rockchip kernel source |
| g29p1 for Mali-G52 | blob requests | 11.46 | blob disassembly |
| g25p0 (Rockchip `develop-5.10`/`6.6`) | kbase | 11.47 | Rockchip kernel source |

Yes, r42p0 (11.37) is lower than r38p2 (11.38). The branches were developed in parallel.

### What the stock blob actually calls

We disassembled the r20p0 blob and listed all 37 ioctl call sites. It uses 25 kbase ioctls (VERSION_CHECK,
SET_FLAGS, JOB_SUBMIT, the memory family, JIT_INIT, timeline and hardware-counter calls among them), maps a
tracking page at offset `0x3000`, and submits job atoms with a 48-byte stride (the layout before "render
passes" were added). Two details decide compatibility:

| Detail | r20p0 blob expects | Removed in |
|---|---|---|
| `MEM_JIT_INIT`, 16-byte `_11_5` layout (`0x4010800e`) | yes | r42p0 onwards; newer kernels only take the 24-byte form with `phys_pages` |
| JIT allocation info items | 40 bytes | newer kernels expect 48 bytes |
| Legacy `HWCNT_ENABLE` (ioctl 9) | used for profiling only | already gone in r38p2 |

So: **r38p2 is the newest kbase that runs the stock blob unchanged**. r47p0 would need a compatibility patch of
roughly 100 lines in the kernel (estimate). Patching the blob instead is impractical: the JIT layout is spread
through the GLES code.

The blob also reads Arm gralloc's private buffer handle directly (version 12, 2 fds, 53 ints, magic
`0x3141592`), so a blob and its gralloc always travel together.

## Mali r38p2 on the stock kernel

This is running on our unit today: a newer, patched kbase under the unchanged stock userspace.

### Source and build

- **Source:** Arm's r38p2 Bifrost kbase from the Google Nest mirror (the most complete public archive of Arm's
  Bifrost releases, r20p0 through r47p0).
- **Build:** out-of-tree against our stock-kernel kit ([stock-kernel-modules.md](stock-kernel-modules.md)),
  with the vendor config, headers and CRCs. All 299 imported symbols exist in the stock kernel with matching
  CRCs; vermagic identical. Output: `mali_kbase_r38.ko`, 706 KB stripped (stock: 515 KB).
- **Caveat in the Nest tree:** its `platform/devicetree` directory is Amlogic code (meson clocks and
  registers), so we don't use it. Two Amlogic fault counters in the core are defined as plain integers by our
  platform file.

### Our Allwinner platform glue

No Allwinner GPU glue is public. We rebuilt it from the stock module's disassembly
([`../mods/kernel/mali/overlay-r38p2/`](../mods/kernel/mali/overlay-r38p2/)):

- device tree clocks 0/1/2 = GPU PLL, Mali clock, bus clock; set the rate on PLL and Mali clock, enable the bus
  clock, release reset, then reparent the Mali clock to the PLL (same order as the vendor);
- runtime power management through the `pd_gpu` power domain, 100 ms autosuspend;
- fixed clock, no devfreq; the regulator is never touched (fixed 0.96 V, as stock);
- **default 700 MHz**, the measured stock clock for this bin. A `gpu_mhz` parameter accepts only frequencies
  listed in the device tree's OPP table; without a table it stays at 600;
- left out on purpose: the protected-mode register (no hardware DRM path on this unit), the vendor's debugfs
  frequency writer (which set any frequency without checking the OPP table or voltage), and its "scene
  control" knob.

An independent review found four things, all fixed before the first load:

1. after system suspend the power domain is cut while runtime PM may still say "active", so the GPU must be
   fully re-initialised on the next power-on. The vendor glue missed this;
2. a failed runtime resume now drops its usage count and requests a re-init, instead of returning a negative
   value r38p2 can't handle;
3. init fails cleanly if the reset line or bus clock is missing, rather than touching a GPU held in reset;
4. frequencies above 600 MHz are only accepted when the OPP table lists them.

### Security status of r38p2

We compared the Nest r38p2 source with r43p0 hunk by hunk. Better news than our first notes suggested:

| CVE | State in Nest r38p2 | What we did |
|---|---|---|
| CVE-2022-38181 | already fixed (all four `NO_USER_FREE` guards) | nothing |
| CVE-2022-46395 | already fixed (user-buffer pin/map/unmap paths match r43p0) | nothing |
| CVE-2023-4211 | already fixed (`process_mm` pinned at context creation) | nothing |
| CVE-2023-26083 | **open by default**: the timeline stream, which carries kernel addresses, is readable by any app | patch `0001`: default off, as in r43p0; root can re-enable it for profiling |
| (hardening) | JIT soft jobs accepted from a process other than the context's creator | patch `0002`: refuse them, as r43p0 does for allocations |

r43p0 also removes the old `JIT_INIT` forms. We did not port that part on purpose: it would break the stock
blob. Our two patches are short; the first one in full:

```diff
-#ifndef MALI_STRIP_KBASE_DEVELOPMENT
-...
-static int kbase_unprivileged_global_profiling = 1;
-#else
 static int kbase_unprivileged_global_profiling;
-#endif
```

### Swapping drivers on a live system

The stock module loads at `post-fs`, before Magisk's `post-fs-data`, and SurfaceFlinger, the boot animation,
the hardware composer and every GL app hold `/dev/mali0` open. You can't just `rmmod` it with the UI running.

The manual test stopped zygote, SurfaceFlinger and the composer service (which also holds the GPU), checked the
refcount was 0, unloaded stock, loaded r38p2 and started everything again, with an automatic reboot as a
safety net:

- UI back in **11 seconds**;
- kernel log: `Kernel DDK version r38p2-01eac0`, our glue reporting 700 MHz (696 MHz actual), GPU arch 7.0.9;
- SurfaceFlinger: `GLES: ARM, Mali-G31, OpenGL ES 3.2 v1.r20p0-01rel0`. **The 2019 userspace driver runs on
  the new kernel driver**, with zero GPU faults.

Unloading the stock driver prints four harmless warnings from a vendor double-release of the GPU clocks, once
per unload. One duplicate-OPP notice at probe (700 MHz is listed twice in the device tree) is also harmless.

At boot, our Magisk module does the same swap in `post-fs-data` when the `mali_r38` flag exists. r38p2 is up at
5.8 seconds into boot. If two boots in a row don't reach "boot completed", the module keeps the stock driver
automatically.

## Why the stock blob can't come along to Android 17

Our plan is a 64-bit Android 17 on a mainline 6.18 kernel ([android-17.md](android-17.md),
[mainline-linux.md](mainline-linux.md)). A 64-bit Android runs SurfaceFlinger, the UI renderer and apps as
64-bit processes, which cannot load a 32-bit library. So the stock r20p0 blob is out, unless we built a
32-bit-only Android 17 (unverified whether AOSP 17 still supports that, and it would throw away the point of
going 64-bit).

A closed-driver Android 17 therefore needs:

1. a **64-bit Mali-G31 Android blob**;
2. a kbase on Linux 6.18 that speaks that blob's UK version;
3. a gralloc that produces buffers in exactly the handle layout the blob expects, on the allocators a modern
   kernel has (DMA-BUF heaps; ION was removed in Linux 5.11);
4. shims for the blob's older Android library dependencies;
5. acceptance that bugs in the blob itself stay unfixable.

Item 1 turned out to be the hard one.

## The hunt for a 64-bit Mali-G31 Android blob

The G31 is a budget GPU, and budget Android devices overwhelmingly ship 32-bit userspace to save RAM. We ran
four research passes (vendor repositories, firmware images, Google TV dumps, a broad web search) plus our own
checks of every candidate. We downloaded only individual files from pinned commits or whole images into an
isolated directory, executed nothing, and read versions with disassembly.

### What we found

| Source | Device / SoC | Arch | Blob version | Android | Verdict |
|---|---|---|---|---|---|
| AOSP `yukawa` vendor package 2024-12-17 (BayLibre) | Amlogic S905X3, G31 MP2 | 64-bit | r16p0 | AOSP main | **older than stock**, built for Amlogic's gralloc1 handle; dead end |
| AOSP `yukawa` vendor package 2025-12-18 | same | 64-bit | none | AOSP main | BayLibre **dropped the blob** and ships Mesa 25.3 Panfrost instead |
| T95 "clean Android 12" image (Orange Pi H618 SDK) | Allwinner H616/H618 | 64-bit | r20p0-01rel0 | 12 | same version as stock; needs ION and Allwinner gralloc; usable but old |
| Chromecast with Google TV 4K (`sabrina`) | Amlogic | **32-bit** userspace | (kernel side r47p0) | 14 | no 64-bit blob |
| Chromecast HD (`boreal`), Onn 4K, Xiaomi, ADT-3, other Amlogic TV dumps | Amlogic | 32-bit | various | various | no 64-bit blob |
| Google TV Streamer (`kirkwood`) | not Mali | n/a | PowerVR GPU | | not applicable |
| Khadas Amlogic GPU library repo | Amlogic G31 (`dvalin`) | 64-bit | **r44p0** (also r25p0, r21p0) | 12 / 13 | real candidate; newer u-r44p1/u-r47p0 builds are 32-bit only |
| Rockchip vendor repo (TinkerBoard Android 14 SDK; also LineageOS 21-23.2 Rockchip trees) | RK3326 / PX30, G31 | 64-bit | **g15p0** (also g7p0/g7p1, r21p0) | 14 | **winner** |
| Rockchip vendor builds for Mali-G52 | Rockchip, Mali-G52 | 64-bit | g25p0, g29p1 | newer | the g29p1 build's hardware check expects arch 7.0 product major 2 (G52); a G31 reports 3, so it refuses; g15p0 is built for the G31 |
| Rockchip `libmali` (Linux) | RK3326 | 64-bit | g24p0 | Linux only (GBM/Wayland/X11) | wrong OS |
| Khadas VIM3L, ODROID-C4, Radxa Zero images | Amlogic | 64-bit | r16p0-r21p0 era | 9 (ODROID-C4), AOSP, preview | old; the Android 16 VIM3L builds moved to Mesa |

Nothing 64-bit exists for the H713 itself. Every Google TV and Android TV dump with a G31 that we could find
runs 32-bit userspace. The newest 64-bit G31 Android blob anywhere is **Rockchip g15p0**, and it is reused
unchanged on every public Android 15 and 16 Rockchip tree we saw. There is no g18p0..g29p1 for the RK3326.

Binary-patching the hardware ID in a G52 blob to make it accept a G31 is possible in theory. We did not pursue
it: it is a hack that would break in ways that are hard to diagnose, on a GPU with different internals.

### Why g15p0 won

| Property | Allwinner r20p0 64-bit | Amlogic r44p0 | **Rockchip g15p0** |
|---|---|---|---|
| Android target | 12 | 12 / 13 | **14** |
| UK version requested | 11.17 | 11.39 | 11.36 |
| Gralloc interface | Allwinner gralloc, HIDL allocator 2.0 | gralloc4 (HIDL mapper 4.0, AIDL allocator V1) | gralloc4 (HIDL mapper 4.0) **+ AIDL allocator V2, graphics common V4** |
| Kernel memory allocator | **ION** (gone since Linux 5.11) | DMA-BUF heaps | DMA-BUF heaps |
| Vulkan | 1.1 inside the blob (32-bit HAL only shipped) | ICD entry present | **yes** |
| OpenCL | no | no | **yes** |
| Size | 18.1 MB | 19.9 MB | 44.9 MB |

g15p0 targets the newest Android, uses standard Arm gralloc4 metadata and DMA-BUF heaps (both in mainline
6.18, so no ION port), includes Vulkan and OpenCL, and needs only UK 11.36, which every modern kbase exceeds.
Its imports show it uses only the standard mapper 4, metadata and AHardwareBuffer APIs, plus Arm's own
metadata type, and allocates through `libdmabufheap`.

## Kernel half on Linux 6.18: r47p0 and g29p1

g15p0 needs a kbase with UK at least 11.36 running on our 6.18 kernel. We ported two:

| | r47p0 | g29p1 |
|---|---|---|
| Source | Arm r47p0 from the Google Nest mirror | Rockchip kernel `develop-6.12` (Arm-based, "g" release) |
| UK version | 11.42 | 11.46 |
| Rough age | early 2024 | around Arm's r54 era; imported by Rockchip 2026-04 / 2026-07 |
| Kernel version gates in the source | up to 6.6 | up to 6.13 |
| Our port patches | 3 | 1 |
| Module name | `mali_kbase.ko` | `bifrost_kbase.ko` |
| Size | 846,640 B | 884,088 B |
| Undefined symbols, all exported by our kernel | 271 | 281 |
| SHA-256 (prefix) | `f73767a8...` | `46867aae...` |

Both build out-of-tree against our Linux 6.18.38 H713 kernel with `LLVM=1`, in the same container as the
kernel, with no modpost warnings. **Neither has run on hardware yet.**

We actually started with g29p1, found Rockchip-specific code (OPP selection, PVTM, wake locks) mixed into the
core and switched to r47p0. Later, with r47p0 done, we went back: the Rockchip parts in the g29p1 core turned
out to be about 16 lines, which three small stand-in headers can satisfy.

### Linux 6.18 API changes we had to bridge

| Change in Linux | Kernel version | What we did |
|---|---|---|
| `$(src)` is relative for external modules | 6.10 | build from `$(KBUILD_EXTMOD)` (r47p0) |
| `EXTRA_CFLAGS` is ignored | (older) | pass the Makefile's `-DCONFIG_MALI_*` defines through `ccflags-y` |
| `del_timer` renamed `timer_delete` | 6.15 | compatibility macros |
| `hrtimer_init` replaced by `hrtimer_setup` (callback at init) | 6.15 | macro that starts with a no-op callback; callers set the real one right after |
| shrinkers allocated with `shrinker_alloc` | 6.7 | two shrinkers converted (r47p0; g29p1 already had it) |
| `fence_value_str` removed from fence ops | 6.13 | compiled out |
| `FMODE_UNSIGNED_OFFSET` moved to `fop_flags` | 6.12 | `FOP_UNSIGNED_OFFSET` (r47p0) |
| platform `remove` returns void | 6.11 | small wrapper (r47p0) |
| `dma_set_max_seg_size` returns void | 6.12 | no error check (r47p0) |
| non-LRU page migration closed to drivers | 6.16 | kbase page migration compiled out; build fails loudly if someone turns it on |

The page-migration one deserves a comment. kbase can make its pages movable so the kernel can compact
memory around them. Linux 6.16 no longer lets drivers do that. We turned the feature off with a hard `#error`
if it is ever re-enabled, rather than leaving a half-working path. The cost is somewhat less effective memory
compaction under GPU load (estimate; not measured).

### The H713 platform glue

Arm ships a generic "devicetree" platform that drives clocks, regulator and power domain from the device tree.
We use Arm's plain version of those files (Rockchip's copy is unmodified Arm code; the Nest copy is Amlogic's)
plus one small file of our own, `mali_kbase_h713.c`
([r47p0](../mods/kernel/mali/overlay-r47p0-mainline/), [g29p1](../mods/kernel/mali/overlay-g29p1-mainline/)).
It does two things.

**Reset handling.** The mainline H713 GPU node is written for Panfrost and lists the GPU reset line(s). Arm's
generic platform doesn't touch resets, which would leave the GPU in reset. Our init releases them at probe and
asserts them again on removal.

**The bus-clock quirk.** The H713 node lists two clocks, `core` and `bus`, Panfrost style. kbase enables every
listed clock at probe. With a plain `operating-points-v2` table, r47p0's frequency scaling then sets **every**
listed clock to the GPU's operating-point rate. The bus clock would be pushed up to GPU speed. Our init takes
the bus clock out of kbase's list and keeps it enabled itself:

```c
static void h713_take_bus_clock(struct kbase_device *kbdev)
{
	int idx = of_property_match_string(kbdev->dev->of_node, "clock-names", "bus");
	unsigned int i;

	if (idx < 0 || (unsigned int)idx >= kbdev->nr_clocks || !kbdev->clocks[idx])
		return;
	h713_bus_clk = kbdev->clocks[idx];
	for (i = (unsigned int)idx; i + 1 < kbdev->nr_clocks; i++)
		kbdev->clocks[i] = kbdev->clocks[i + 1];
	kbdev->clocks[--kbdev->nr_clocks] = NULL;
}
```

g29p1's frequency code uses the OPP core, which only drives the first clock, so it wouldn't overclock the bus.
But runtime PM and clock-rate tracing still walk the whole list, so we apply the same fix there. The cost: the
bus clock stays on while the GPU is runtime-idle, a small idle power cost.

For g29p1 the glue also initialises the DVFS lock that Rockchip's devfreq code expects, and the stand-in
headers make Rockchip's "system monitor" registration return `-ENODEV`, which the core already treats as "no
system monitor".

**Device tree match** (our HY450 DTB): `arm,mali-bifrost` compatible, interrupt names job/mmu/gpu (kbase accepts
lower case), `mali-supply`, resets, power domain and `operating-points-v2` all line up.

**Panfrost conflict.** The mainline kernel builds Panfrost as a module, and it binds the same node. When kbase
is used, Panfrost must be blacklisted.

## CVE status of the new kernel drivers

Arm publishes full releases, not fix diffs, and its security pages were not readable by our tools. So the
analysis uses NVD's affected-version ranges plus the fix diffs Arm shipped with r47p0.

**Shipped with r47p0:** six CVE fix diffs from 2024. All six are already in the r47p0 tree. We checked by
content match per hunk; one was restructured upstream and we checked it by hand as equivalent.

**Later CVEs whose ranges include Bifrost r47p0:**

| CVE | Type (where stated) | In CISA KEV | Likely status in g29p1 |
|---|---|---|---|
| CVE-2024-6790 | hang | no | probably fixed (by era, inferred) |
| CVE-2025-0427 | | no | probably fixed (by era, inferred) |
| CVE-2025-0819 | | no | probably fixed (by era, inferred) |
| CVE-2025-3212 | use-after-free | no | probably fixed (by era, inferred) |
| CVE-2026-0001 | | no | probably open (ranges list r54p1-r54p2 as affected) |
| CVE-2026-12285 | | no | probably open |
| CVE-2026-12387 | | no | probably open |
| CVE-2026-7477 | use-after-free | no | probably open |
| CVE-2026-9040 | race | no | probably open (Bifrost r54p2 still listed affected; no fix release named) |

All nine are **open in r47p0**. g29p1 additionally contains two Rockchip use-after-free fixes (kctx kobject,
2025-06; kctx list, 2025-10). Which Arm CVEs it fixes can't be read from the CVE records, because they name
Arm's "r" releases, not Rockchip's "g" ones.

Not applicable to us: CVE-2024-4610 (r34-r40 only), CVE-2025-0072 and other Valhall/CSF-only bugs, CVE-2026-7476
(r49p3 and later), and the userspace-only CVE-2025-1246 and CVE-2026-9034.

The newest public Bifrost kbase sources stop at r47p0 for Nest and LineageOS; Rockchip's g29p1 is the newest of
all.

## Do the security fixes cost performance?

Short answer: not in any way we could measure, and there is no reason to expect much.

What we know:

- **We did not benchmark the GPU before and after.** The r38p2 swap was judged by "UI back in 11 s, no GPU
  faults, SurfaceFlinger on the same blob", not by frame times.
- The kbase fixes we looked at are checks on memory-management paths: reference counts on aliased memory,
  "no user free" flags, which process may allocate, whether a user buffer may be written, who may read the
  timeline. These run when memory is allocated, imported, mapped or freed, not per draw call or per pixel
  (estimate based on reading the fixes).
- The one system-wide hardening we did measure, `init_on_free=1` on the stock kernel, showed no cost in CPU,
  memory throughput, app start or boot time (see [stock-kernel-modules.md](stock-kernel-modules.md)).
- On the stock GPU, the real performance lever is the clock, and ours already runs at the top OPP.

So the expected cost is somewhere between zero and noise (estimate). If you want numbers, run a GLES
benchmark such as glmark2-es2 on both drivers; we plan to on the first mainline boot.

## g29p1 versus r47p0

| | r47p0 | g29p1 |
|---|---|---|
| UK | 11.42 | 11.46 |
| Interface changes | | 11.43/11.44: sync-flag and SAME_VA queries; 11.45: a child process may use an inherited `/dev/mali0` fd again; 11.46: drops job-manager incremental rendering (`renderpass_id` becomes padding, atom size unchanged at 64 B) |
| Blob compatibility | g15p0 (11.36) and r44p0 (11.39) load | same; the incremental-rendering fallback for tiler out-of-memory scenes is gone (something to test) |
| Security | 6 shipped 2024 fixes | the same plus Rockchip's 2025 use-after-free fixes and, by era, probably Arm's 2025 fixes |
| Code delta | | +6,192 / -4,544 lines in 158 core files; biggest in MMU (1,299), core (1,236), a new MMU fault decoder with readable fault reasons, job scheduler (534), hardware-issue table with newer errata (437), memory (351), devfreq (253) |
| New sysfs | | `utilisation`, `utilisation_period`, `total_gpu_mem`, `private_gpu_mem` |
| Frequency scaling | sets every listed clock itself (needed our bus-clock fix) | OPP core, first clock only |
| Kernel support | gates up to 6.6, 3 port patches | gates up to 6.13, tested by Rockchip on 6.12, 1 port patch |
| Lost compared with r47p0 | | nothing relevant to a G31 (Amlogic fault counters and meson extras, not needed) |

Our choice for the closed route is **g29p1**: newer fixes, fewer local patches, closer to current kernels.
r47p0 stays as a known-good fallback. To use the old r20p0 blob on r47p0 or g29p1 you would need the JIT
compatibility patch mentioned earlier; with g15p0 you don't.

## Mesa 26.3.1 Panfrost for Android 17

The open route needs no blob, no kbase and no special gralloc. It is also what the mainline H713 project already
runs on Linux, and what BayLibre switched its G31 Android reference board to. It is our plan for the first boot.

### What we built

| Input | Version | Note |
|---|---|---|
| Mesa | **26.3.1** | checksum matches the release notes |
| libdrm | 2.4.134 | Mesa's wrap pins 2.4.133; no published checksum file for 2.4.134 |
| Android NDK | **r30** (30.0.16248370) | checksum matches the download page |
| Meson | 1.12.1 | the container's 1.3.2 is too old |
| Host shader tools | LLVM 20, libclc, SPIR-V tools | for Mesa's build-time shader compilers |

Configuration, in short: Android platform, SDK level 37 (Android 17), Panfrost Gallium driver plus PanVK
Vulkan, GLES 1/2/3, EGL and GBM on, LLVM off, `-mcpu=cortex-a53`.

Checks on the output:

- ELF notes say API 37 / NDK r30;
- it links only NDK libraries plus libdrm (Android's own libraries are stubs at link time and real on the
  device);
- no instruction newer than ARMv8.0 outside the compiler's outline-atomics helpers, which pick the right path
  at runtime, so it is safe on our Cortex-A53;
- the driver knows the Mali-G31 by product ID; PanVK is built for Bifrost (v6/v7) and v10-v14.

Packaged with Android's loader names (`libEGL_mesa.so`, `libGLESv2_mesa.so`, `vulkan.mesa.so`, `libgbm_mesa.so`
and friends) as a 6.3 MB archive, 46 MB unpacked, in [`../mods/gpu-android/`](../mods/gpu-android/) with its
SHA256SUMS. Properties as on BayLibre's board: `ro.hardware.egl=mesa`, `ro.hardware.vulkan=mesa`, minigbm with
the `gbm_mesa` backend, and `drm_hwcomposer`.

Open items: the Vulkan library still carries the soname `libvulkan_panfrost.so`, which Android's loader wants
to match the file name (fix with `patchelf` or build in-tree); and an NDK build has no gralloc 4 path, so buffers
go through minigbm. In the real Android tree Mesa is built in-tree; this build is the reference and a quick
test. **Not run on hardware yet.**

## Panfrost versus the closed driver

| | Stock r20p0 blob | Mesa 26.3.1 Panfrost on G31 |
|---|---|---|
| Architecture | 32-bit only | 64-bit |
| OpenGL ES | **3.2** + Android Extension Pack | GLSL ES 320 accepted, but **no geometry or tessellation shaders**, so effectively **ES 3.1 plus most 3.2 extras** |
| Extras | geometry, tessellation, protected content (secure video), `EXT_YUV_target`, OVR multiview, Arm framebuffer fetch and program binary | advanced blend (coherent), ASTC LDR+HDR and decode mode, framebuffer fetch, pixel local storage, robustness, multisampled render-to-texture, texture buffers, sample shading, primitive bounding box |
| Vulkan | none on our device (r20p0 carries Vulkan 1.1 in the H618 build) | PanVK builds but **refuses Bifrost** unless `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1`; it would report 1.3; not conformant on G31 |
| OpenCL | none (g15p0: yes) | none |
| Protected content | yes | no |
| Security fixes | blob bugs unfixable | open source, maintained |
| Kernel side | kbase, out of tree | Panfrost, in mainline |
| Gralloc | must match the blob's handle layout | minigbm `gbm_mesa`, generic |

For our G31 that means **GLES only** on the open route: SurfaceFlinger and the UI renderer on GLES, Vulkan for
the UI switched off (`ro.hwui.use_vulkan=false`). That is the same as stock today.

### Performance expectations

There is no current like-for-like Panfrost versus blob benchmark on a G31. The best we found is old and
indirect: a 2021 forum thread measured glmark2-es2 on a Mali-G52 at about 1,119 with the r16p0 blob versus
about 800-860 with Panfrost from Mesa 21.1. Panfrost's Bifrost compiler has improved a lot since 2021.

Our expectation (estimate): Panfrost at or somewhat below the blob in heavy 3D, about the same for UI work. The
gains on the new system come from elsewhere: 64-bit userspace, a current kernel with GPU frequency scaling and
thermal control (stock is fixed at 700 MHz with no GPU throttling of its own), and a current Android. The
keystone warp on the mainline H713 project, done on the GPU with Panfrost, takes 1.78 ms per 1080p frame.

We will measure glmark2-es2 on stock and on the first mainline boot. The closed route only gets built out if
that shows a real gap.

## Gralloc: mapper 5 and a mapper 4 adapter

Gralloc is Android's graphics buffer allocator. It has two sides: the **allocator** service that creates
buffers, and the **mapper** that every process uses to import, lock and describe them. GPU drivers, the
composer and the camera all depend on it.

### What Android 17 wants

| Vendor target level | Allowed mapper | Allowed allocator |
|---|---|---|
| FCM 8 (Android 14) | HIDL mapper 4.0 still allowed | |
| FCM 202404 / 202504 / 202604 | **stable-C mapper 5 only**, no HIDL mapper | AIDL allocator V1-V2 |

Android 17's `libui` still has client code for gralloc 2, 3, 4 and 5 (it tries 5 first), and mapper 4.0 is
still built. So a mapper-4-only vendor works if it declares target level 8. That is acceptable for an
uncertified build but ages out with the next Android.

Mapper 5 is also simpler at runtime: it is a plain shared library loaded into each process through a stable C
interface, instead of a HIDL service.

### What the closed blob wants

g15p0 calls `IMapper 4.0::getService`, the standard gralloc4 metadata decoders, Arm's own metadata type, the
AIDL allocator descriptor and AHardwareBuffer. It also calls `AHardwareBuffer_getNativeHandle`, so to be safe we
keep Rockchip's private handle layout.

### Our design

- **Mapper 5 for the system**, AIDL allocator V2, vendor target level 202604.
- An **in-process `mapper@4.0` adapter** for the blob: a vendor library whose `getService` returns a mapper 4
  object implemented on top of our mapper 5 code in the same process. No HIDL service runs.

The gain is mostly future-proofing. RAM saving is maybe 2-5 MB (estimate) and the frame-time effect negligible,
because the mapper isn't on the per-frame path.

### Sources

| Source | What it gives us |
|---|---|
| Rockchip gralloc shipped with g15p0 (Android 14 SDK), and its LineageOS 23.2 port (Android 16 build system, graphics common V7) | the **base**: the handle layout the blob expects; AIDL allocator V1 + HIDL mapper 4; core equivalent to Arm r41p0 (its mapper differs by 54 lines) |
| Amlogic's fork of Arm's gralloc (public, 2025-12) | the only public copy of Arm's **stable-C mapper 5** (about 600 lines, Amlogic parts behind a define) and **allocator V2** (`allocate2`, `isSupported`, `getIMapperLibrarySuffix`, about 110 lines), plus Arm's newer API-neutral `mapper_common` layer |
| Arm gralloc r41p0 (public on Arm's GitLab) | reference for the common core |

Amlogic's handle has extra fields, so we keep Rockchip's. Work plan: port Arm's `mapper_common` and
`mapper_types` onto the Rockchip core, add the stable-C mapper (Amlogic parts off), add the allocator V2
methods, then build the mapper 4 adapter. All of it needs the Android 17 tree to compile, so it waits for that.

On the Panfrost route none of this is needed: minigbm with `gbm_mesa` does the job.

## Where it all stands

| Piece | State |
|---|---|
| Stock r20p0 analysis (blob ioctls, handshake, gralloc handle, kernel CVEs) | done |
| Mali r38p2 + patches on the stock 5.4 kernel | **running on our unit**, loaded at boot, auto-fallback |
| 64-bit G31 blob search | done; Rockchip g15p0 chosen |
| kbase r47p0 on Linux 6.18 | built, not run |
| kbase g29p1 on Linux 6.18 | built, not run; preferred for the closed route |
| Mesa 26.3.1 Panfrost for Android 17 | built, not run; plan for first boot |
| Gralloc mapper 5 + mapper 4 adapter | designed, sources picked; needs the Android 17 tree |
| glmark2 comparison stock vs Panfrost | planned for the first mainline boot |

## Raw notes and sources

- [`../docs/own-os.md`](../docs/own-os.md): the blob hunt, UK versions, r47p0 and g29p1 ports, CVE check,
  Mesa build, Panfrost comparison, gralloc research, all dated.
- [`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md): stock GPU driver, ABI and CVE overview.
- [`../docs/v3-plan.md`](../docs/v3-plan.md): r38p2 build, glue review, CVE status, live swap and boot
  results, GPU idle measurement.
- [`../re/mali/REPORT.md`](../re/mali/REPORT.md): r20p0 blob disassembly (ioctl table, handshake, gralloc
  handle).
- [`../re/mali-kernel/REPORT.md`](../re/mali-kernel/REPORT.md) and
  [`../re/mali-kernel/ROUTES.md`](../re/mali-kernel/ROUTES.md): stock kbase disassembly, CVE table, routes to a
  patched driver.
- [`../mods/kernel/mali/`](../mods/kernel/mali/): r38p2 glue and patches; r47p0 and g29p1 overlays, patches,
  build scripts, outputs and SHA256SUMS.
- [`../mods/gpu-android/`](../mods/gpu-android/): the Mesa 26.3.1 Panfrost package and cross file.
- [`../re/newos/`](../re/newos/): the scripts behind the blob search, ports, CVE check, Mesa build and gralloc
  research.
- [`../docs/log.md`](../docs/log.md): dated log.

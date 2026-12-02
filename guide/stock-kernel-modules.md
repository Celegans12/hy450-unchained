# Building modules for the stock kernel

The HY450's kernel is a vendor build of Linux 5.4.99 whose source was never published. You can't rebuild a
kernel you don't have, but you can load your own modules into it, provided they match the running kernel
exactly. This page shows how we built a module kit from the firmware itself, proved it with two tiny test
modules, and then wrote `hy450fix.ko`, which closes holes that no userspace fix can reach.

## Contents

- [Why modules, and why it is possible](#why-modules-and-why-it-is-possible)
- [What a module has to match](#what-a-module-has-to-match)
- [Building the kit](#building-the-kit)
- [Checking a module before it goes near the device](#checking-a-module-before-it-goes-near-the-device)
- [The namespace surprise](#the-namespace-surprise)
- [hello.ko and initcheck.ko](#helloko-and-initcheckko)
- [hy450fix.ko](#hy450fixko)
- [Loading modules at boot](#loading-modules-at-boot)
- [What this approach can and cannot fix](#what-this-approach-can-and-cannot-fix)
- [Raw notes and sources](#raw-notes-and-sources)

## Why modules, and why it is possible

Three options exist for fixing a kernel you have no source for:

| Goal | Feasible? | How |
|---|---|---|
| Read and understand the kernel | yes | DWARF debug info, Ghidra; see [reverse-engineering.md](reverse-engineering.md) |
| Rebuild the whole kernel from decompiled code | no | 2,336 source files, and decompiler output is not source |
| Add your own modules | **yes** | exact config, headers and symbol CRCs are all in the firmware; modules are not signed |
| Hot-patch specific bugs | per bug, with effort | a module that swaps pointers or redirects functions |
| A fully patched kernel | only with source | or leave the vendor kernel for mainline: [mainline-linux.md](mainline-linux.md) |

The stock kernel config makes the module route open:

| Config | Value | Why it matters |
|---|---|---|
| `MODULES` | y | modules can be loaded at all |
| `MODULE_SIG` | not set | no signature needed |
| `MODVERSIONS` | y | every imported symbol is checked by CRC, so a mismatch fails safely at load instead of crashing later |
| `IKCONFIG` | y | the exact build config is inside the kernel (5,318 lines) |
| `IKHEADERS` | y | the exact build headers are inside the kernel (an xz tarball of 8,239 files, Allwinner headers included) |
| `KALLSYMS_ALL` | y | every symbol's address is listed |
| `DYNAMIC_FTRACE_WITH_REGS` | y | function redirection via ftrace is possible in principle |

The July kernel also ships unstripped, with full debug info, which gave us the 10,290 export CRCs and exact
addresses for everything.

Loading a module needs real root (`CAP_SYS_MODULE`). On our unit that is Magisk. The vendor's own setuid
"root" binaries don't have the full capability set.

## What a module has to match

A Linux module is loaded only if a handful of things agree with the running kernel. Get any of them wrong and
the best case is a refusal, the worst case a module that loads and corrupts memory.

| Item | Stock value / source |
|---|---|
| `vermagic` string | `5.4.99-00047-g6e7b40416978-dirty SMP preempt mod_unload modversions ARMv7 p2v8` |
| `struct module` size | 0x280 bytes (checked in the `.gnu.linkonce.this_module` section) |
| CRC of every imported symbol | from the 10,290 `__crc_*` symbols in `vmlinux` (`module_layout` = `0x8547cf56`) |
| Struct layouts | from the embedded headers plus the embedded `.config` |
| Stack protector | the vendor uses a per-task canary through a GCC plugin, not the global `__stack_chk_guard` |
| Symbol namespaces | some exports live in namespaces and must be imported by name (see below) |

## Building the kit

The kit is a set of shell scripts in [`../mods/kernel/`](../mods/kernel/). In order:

1. **Extract headers and CRCs** (`01_kheaders.sh`). Find the `kernel_headers_data` symbols in `vmlinux`,
   convert their addresses to a file offset, cut out the xz tarball and unpack it. Then dump every `__crc_*`
   symbol to a text table.
2. **Fetch a vanilla Linux 5.4.99** for its kbuild scripts and build host tools.
3. **Assemble the kit** (`05_kit.sh`):
   - copy vanilla 5.4.99, drop in the stock `.config`;
   - write `auto.conf` and `tristate.conf` ourselves, so kbuild never runs Kconfig and never regenerates the
     vendor's `autoconf.h`;
   - overlay the stock headers (generated ones included) on top;
   - run `modules_prepare`, then compare the vanilla-generated `asm-offsets.h` with the stock one, and overlay
     the stock headers again;
   - generate `Module.symvers` from the stock CRC table, with export types and namespaces (`33_namespaces.py`).
4. **Build a module** with `08_check.sh <dir>`, which also runs the checks below.

The compiler: the vendor used Linaro GCC 5.3 (2016). That release is no longer downloadable; the Linaro
download site now redirects. We use the **Arm GNU Toolchain 10.3-2021.07** (`arm-none-linux-gnueabihf`). The
calling convention is the same, and module ABI doesn't depend on the compiler version as long as the struct
layouts come from the right headers and config.

The stack protector needed care. The vendor kernel uses the ARM per-task stack canary plugin. Out-of-tree
module builds skip the arch step that normally passes it the right offsets, so our build passes them itself:

```sh
# from 08_check.sh: values read from the stock asm-offsets.h (THREAD_SZ_ORDER 1, TI_STACK_CANARY 24)
SSP="-fplugin-arg-arm_ssp_per_task_plugin-tso=1 -fplugin-arg-arm_ssp_per_task_plugin-offset=24"
make -C $KDIR M=$W KCFLAGS="$SSP" modules
```

The host tools (flex, bison, m4, the GMP/MPC/MPFR, libelf and OpenSSL headers) were unpacked from Ubuntu
packages into a private directory, so the kit builds without root on the build machine.

## Checking a module before it goes near the device

`08_check.sh` builds the module and then compares it with a stock vendor module (`mali_kbase.ko` from the
firmware):

1. `vermagic` identical;
2. `this_module` section size identical (0x280);
3. every entry in the module's `__versions` table has the same CRC as the stock kernel exports;
4. no references to `__stack_chk_guard` (which this kernel doesn't export).

Only a module that passes all four gets copied to the device. The same checks are reused for the vendor
driver reconstructions in [reverse-engineering.md](reverse-engineering.md) and for the Mali driver in
[gpu-drivers.md](gpu-drivers.md).

## The namespace surprise

Our first `hy450fix.ko` passed every offline check and was still refused on the device:

```
uses symbol kern_path from namespace VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver,
but does not import it
```

(Yes, that is the real namespace name. The Android common kernel uses it to discourage drivers from
poking at VFS internals.) The stock kernel puts 15 VFS internals and 25 usb-storage symbols in namespaces.
A CRC table doesn't record that, so our `Module.symvers` didn't either.

The fix was to read the namespaces straight out of the kernel's export tables. One more detail: on ARM32 the
5.4 export table entries are plain pointers (value, name, namespace), not the relative offsets 64-bit kernels
use. `33_namespaces.py` parses them and writes a `Module.symvers` with namespaces; `34_nscheck.sh` lists which
namespaced symbols a module imports. `hy450fix` then got a `MODULE_IMPORT_NS(...)` line and loaded. The Mali
driver uses no namespaced symbols, so its binary did not change.

## hello.ko and initcheck.ko

**`hello.ko`** is the smoke test: it prints the calling process and PID on load and says goodbye on unload. It
touches enough struct-heavy API that a wrong layout would show. Offline it matched on vermagic, module size
and its 4 import CRCs. On the device it loaded and unloaded cleanly: the first self-built module to run on the
stock kernel.

**`initcheck.ko`** answers one question and leaves. After our OTA v3 added `init_on_free=1` to the kernel
command line, we wanted proof the kernel actually honoured it, not just that the string was there. The module
reads the two static keys, prints them and refuses to stay loaded:

```c
static int __init ic_init(void)
{
	pr_info("initcheck: init_on_alloc=%d init_on_free=%d\n",
		static_key_enabled(&init_on_alloc) ? 1 : 0,
		static_key_enabled(&init_on_free) ? 1 : 0);
	return -EAGAIN;	/* report and unload immediately */
}
```

Result: `init_on_alloc=0 init_on_free=1`. We measured the cost before and after:

| Test | Before | After `init_on_free=1` |
|---|---|---|
| CPU control (sha256 of 256 MB) | 1.23-1.25 s | 1.24-1.32 s |
| memchurn (64 MB x 40 alloc/touch/free) | 461 MB/s | 469 MB/s |
| VLC cold start (3 runs) | 1199 / 589 / 583 ms | 1183 / 575 / 563 ms |
| Play Store cold start | 1791 / 977 / 1021 ms | 1714 / 1024 / 1007 ms |
| YouTube TV cold start | 1282 / 1148 / 1203 ms | 1403 / 1232 / 1172 ms |
| Boot to screen enabled | 21.6 s | 20.6 s |

No measurable cost. The reason: with `init_on_free`, 5.4 skips zeroing at allocation for pages that were
zeroed when freed, so the work moves rather than doubles.

## hy450fix.ko

`hy450fix` is a hot-fix module for the exact July 2025 kernel. It fixes the projector control driver's crash
bugs and puts a guard on the device nodes that map physical memory.

### Why a kernel module and not a userspace fix

Some of these holes can be narrowed from userspace with file permissions, and our Magisk module does that
(`lock_nodes`). But file permissions can't fix a NULL dereference in a sysfs handler, can't bounds-check an
index, and can't limit an `mmap` length inside a vendor driver. Root processes ignore file modes anyway, and
several of these nodes are used by root services.

### How it patches: pointer swaps, not code patches

The obvious tool for live-patching on this kernel is ftrace: register a callback on the buggy function and
redirect execution to a fixed copy. We looked and rejected it. On this ARM32 build, the ftrace hook
(`__gnu_mcount_nc`) is called **after** the function has already pushed its stack frame. Redirecting from
there would leave that frame on the stack. It can be made to work, but it is the kind of cleverness that
produces rare crashes.

Instead, `hy450fix` swaps function pointers the kernel already calls through:

- the sysfs `show`/`store` pointers in the projector driver's attribute table;
- the `mmap` and `unlocked_ioctl` pointers in each guarded device's `file_operations`.

It only writes to memory that is genuinely writable (`.data` and `.bss` of the kernel, or the writable part of
a module). Where a vendor module's `file_operations` table is read-only, it makes a guarded copy and points the
character device at the copy instead. That covers every open from then on; files already open keep the old
table.

### Load-time safety checks

The module trusts nothing it hasn't checked. On load it:

1. refuses unless `uname` release **and** version string are exactly the July build
   (`5.4.99-00047-g6e7b40416978-dirty`, `#539 ... Jul 31 2025`);
2. checks that each projector attribute it patches has the expected name and the expected `show`/`store`
   addresses (taken from our unstripped `vmlinux`; ARM32 has no address randomisation);
3. checks the remap driver's ioctl pointer before treating that address as its `file_operations`;
4. for module-owned devices, looks the table up by name in that module's own symbol table and checks the
   character device really points at it.

Any mismatch skips that fix and logs why, rather than writing somewhere wrong. A short extract:

```c
for (i = 0; i < ARRAY_SIZE(prj_expect); i++) {
	const struct prj_expect *e = &prj_expect[i];
	struct class_attribute *x = &ca[e->idx];

	if (!x->attr.name || strcmp(x->attr.name, e->name) ||
	    (unsigned long)x->show != e->show ||
	    (unsigned long)x->store != e->store) {
		pr_err(HY "prj attr %d (%s) not as expected, prj fixes skipped\n",
		       e->idx, e->name);
		return -EINVAL;
	}
}
```

There is deliberately **no unload**: once pointers are swapped, some caller may be sitting in our code. To
revert, reboot without loading it.

### Part 1: projector control fixes (always on)

| File | Stock bug | hy450fix behaviour |
|---|---|---|
| `bl_duty` (read and write) | NULL dereference, because the HY450 has no backlights; with `panic_on_oops=1` this reboots the device | returns `ENODEV` unless a backlight exists and the index is valid |
| `blid`, `fanid` (write) | any number is stored, later used as an array index | refused if out of range |
| `speedlevel` (write) | indexes the fan arrays with the unchecked fan index; signed clamp lets negatives through | refused unless the current fan index is valid |
| all of the above, plus `fan2power` | unparsable input makes the vendor code use an uninitialised stack value | refused, matching the vendor parser exactly (base 10, no trimming) |

`fan2power=0` is allowed. An early version refused it, because we believed it triggered the fan watchdog's
power-off. The driver reconstruction showed the opposite: that write pauses the watchdog, and the vendor's
screen-off screensaver depends on it. See [reverse-engineering.md](reverse-engineering.md).

### Part 2: the device guard (audit, then enforce)

These device nodes can map or read physical memory:

| Node | Owner | How the guard attaches |
|---|---|---|
| `/dev/hidtvreg` | `hidtvreg_dev` module | in place |
| `/dev/cpu_comm` | `cpu_comm_dev` module | in place |
| `/dev/demux` | `demux_dev` module | in place |
| `/dev/mcu_comm` | `mcu_comm_dev` module | in place |
| `/dev/bufmem` | `bufmem_dev` module | in place (not loaded on our unit) |
| `/dev/sunxi_memremap` | built into the kernel | in place |
| `/dev/cedar_dev` | `sunxi_ve` (video engine) | guarded copy (read-only table) |
| `/dev/cedar_go` | `google_ve` (VP9/AV1 engine) | guarded copy (read-only table) |

Before blocking anything we needed to know what legitimate users do. So the guard starts in **audit mode**: it
records every distinct `mmap` (offset range, largest length) and `ioctl` (command) per device, user ID and
process name, and shows the table in `/proc/hy450fix` (mode 0600). Records are merged per device and process,
so a busy decoder doesn't fill the 256-entry table.

Limits are set by writing to the same file, and only take effect after `enforce 1`:

```
limit cedar 0x1000 0 0     # max mmap length 0x1000, page offset 0..0
enforce 1
```

What the audit showed during real use (H.264 recording, HEVC and VP9 hardware playback in VLC, YouTube, the
keystone screen, the live-TV app):

- every Cedar `mmap`, by the media server and the codec service, encoder included, was **page offset 0,
  length 0x1000**;
- Cedar ioctls 0x101-0x107, 0x206/0x207, 0x310/0x311, 0x502/0x503/0x506;
- `mcu_comm` ioctl `0xc0845f01`, by the root TV server only;
- **nobody** used `hidtvreg`, `demux`, `sunxi_memremap` or `cedar_go`. (YouTube on this unit decodes H.264 on
  the main video engine.)

So `limit cedar 0x1000 0 0` plus `enforce 1` is the exact fix for the "map any length" bug in the video
engine driver. It is enforced on our unit, with zero denials during HEVC/VP9 playback and H.264 encoding.
`cedar_go` stays in audit mode until something actually opens it.

### Results on the device

- `bl_duty` read returns `ENODEV` instead of rebooting.
- Writes to `bl_duty`, `blid 5`, `fanid 7` and `fanid x` are refused; the device keeps running.
- The driver reports 0 backlights and 1 fan PWM at load, which matches the device tree.
- Video playback and encoding work with the Cedar limit enforced.
- The module loads at every boot from our Magisk module, with the saved limits applied.

## Loading modules at boot

Our Magisk hardening module loads stock-kernel modules from its `post-fs-data` stage when a flag file exists:

| Flag | What it loads |
|---|---|
| `hy450fix` | `hy450fix.ko`, then applies `hy450fix.limits` |
| `mali_r38` | swaps the stock GPU driver for our Mali r38p2 build, with an automatic fallback to stock after two failed boots |

The Mali swap is the biggest module we built for this kernel: 299 imports, all CRCs matching, vermagic
identical. It has its own page: [gpu-drivers.md](gpu-drivers.md).

## What this approach can and cannot fix

It can fix bugs in code the kernel calls through a pointer we can reach: sysfs handlers, file operations,
driver callbacks. It can add checks in front of a driver and log what userspace does. It can replace a whole
loadable driver (as with the GPU).

It cannot fix bugs deep inside built-in core code that is called directly, not through a table. It can't
backport five years of 5.4 stable fixes; the stock kernel is 5.4.99 from February 2021 and missed about 200
later point releases (estimate). For that you need a different kernel, which is where
[mainline-linux.md](mainline-linux.md) comes in.

## Raw notes and sources

- [`../mods/kernel/`](../mods/kernel/): the kit scripts (`01`..`35`), `hello`, `initcheck`, `hy450fix`
  sources, the Mali build, `device-test.sh` (the on-device steps).
- [`../docs/v3-plan.md`](../docs/v3-plan.md): the build kit, `hy450fix` design, review, audit and enforce
  history, `init_on_free` benchmark.
- [`../docs/kernel.md`](../docs/kernel.md): the stock kernel, its config and what is feasible.
- [`../re/kernel/REPORT.md`](../re/kernel/REPORT.md): the vendor driver bugs `hy450fix` addresses.
- [`../re/drivers-tv/REPORT.md`](../re/drivers-tv/REPORT.md): the physical-memory device nodes.
- [`../docs/log.md`](../docs/log.md): dated log.

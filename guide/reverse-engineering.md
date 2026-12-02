# Reverse engineering the vendor kernel drivers

The HY450 runs a 32-bit Linux 5.4.99 kernel full of Allwinner and vendor drivers, and nobody ever published
its source. The kernel image in the firmware, however, still carries its full debug information. We used that
debug info, gdb and Ghidra to turn every vendor-written function (about 2,100 of them) back into C that
compiles against the original kernel, and learned a lot about the projector on the way.

This page explains how that worked, what we found inside the drivers, and how we analysed the Android apps and
framework sitting on top of them.

## Contents

- [Why this was possible at all](#why-this-was-possible-at-all)
- [What we started with](#what-we-started-with)
- [Step 1: find the vendor code](#step-1-find-the-vendor-code)
- [Step 2: match it against public source](#step-2-match-it-against-public-source)
- [Step 3: dump the data with gdb](#step-3-dump-the-data-with-gdb)
- [Step 4: decompile with Ghidra](#step-4-decompile-with-ghidra)
- [Step 5: rewrite as readable C](#step-5-rewrite-as-readable-c)
- [Step 6: prove it by compiling against the stock kernel](#step-6-prove-it-by-compiling-against-the-stock-kernel)
- [The drivers, one by one](#the-drivers-one-by-one)
- [What the drivers told us](#what-the-drivers-told-us)
- [Loadable modules without debug info](#loadable-modules-without-debug-info)
- [Apps, framework and native libraries](#apps-framework-and-native-libraries)
- [What is published and what is held back](#what-is-published-and-what-is-held-back)
- [Limits and open ends](#limits-and-open-ends)
- [Raw notes and sources](#raw-notes-and-sources)

## Why this was possible at all

Normally a phone or TV-box kernel ships stripped: you get machine code and, if you are lucky, a symbol table
recovered from `kallsyms`. That gives you function names and nothing else. Decompiler output from such a
binary is a reading aid, not source, and we said as much in our early notes.

The July 2025 firmware for the HY450 (kernel `5.4.99-00047`, build `#539`) was different. The vendor shipped
the kernel ELF **unstripped, with full DWARF debug info**:

| What | Size / count |
|---|---|
| `.debug_info` section | 157 MB |
| `.debug_line` | present (every instruction maps to file and line) |
| Text symbols | 55,413 |
| Compile units (source files) | 2,336 |
| Exported symbol CRCs | 10,290 |

DWARF is the information a debugger uses. For every function it records the real name, the source file, the
start line, the parameter names and types. For every global or static variable it records the type and, for
initialised data, the initial value sits right there in `.data`. Every struct is described down to the byte
offset of each member. Nobody intended to publish this. It was simply left in.

It even names the vendor's build tree: an Allwinner "longan" BSP (H713 SDK V1.3) on top of the Android common
kernel `android11-5.4`. So we knew which public code bases to compare against.

## What we started with

- The verified July factory image, unpacked offline. No step on this page touched the device except the
  measurements we call out explicitly, and those were read-only.
- The unstripped `vmlinux` with DWARF.
- The device tree, decompiled with `dtc`.
- The vendor's loadable modules (`.ko`), the init `.rc` files, `ueventd.rc` and the compiled SELinux policy.
- Live, read-only probes with root on our own unit, for things only the running system can tell you (which
  drivers bound, register values, interrupt rates).

## Step 1: find the vendor code

Out of 2,336 compile units, most are plain Linux or Android common kernel files. We wanted the ones the vendor
wrote or changed. Two filters did it:

1. Files that do not exist in upstream Linux 5.4 at all (113 files).
2. Files with a sunxi name that replace a mainline file (23 files).

That gave **136 vendor files holding 2,121 functions and 1,978 globals and tables**. Every one of them now had
a name, a file, a line number and a type. The inventory is in the `out/` tables of the `re/vendor-drivers`
scripts (`cu_vendor_set`, `vendor_funcs.tsv`, `vendor_data.tsv`).

Edits the vendor made inside ordinary kernel files (not sunxi-named) are not covered by this filter. A fair
diff for those needs the exact Android common kernel tag as a baseline, not vanilla 5.4.99, which is noisy.
That is still open.

## Step 2: match it against public source

Allwinner never published an H713 SDK, but its "longan" BSP for other chips of the same family is out there in
a few places. Two public 5.4.61 longan trees carry the sun50iw12 files (the H713's internal name), and a newer
5.15+ Radxa BSP has some of them too.

Matching was done by line numbers. DWARF tells us at which source line each vendor function starts. For each
public candidate file we computed where its functions start and scored the agreement. A file where every
function starts on exactly the same line is almost certainly the same file; a file where the functions are all
present but shifted by a constant is the same code with a few edits above them.

| Result for the 136 vendor files | Count | Meaning |
|---|---|---|
| Line-exact match | 40 | the public file is the vendor source |
| Same code, shifted lines | 42 | public file plus small edits between 5.4.61 and the 2025 build |
| Partial or weak match | 21 | public base plus vendor additions |
| No match | 32 | 6 are Android common kernel files (public in AOSP), the rest are truly unpublished |

The truly unpublished ones are the interesting part. They include the projector control driver
(`pwm_fan.c`, which owns `/sys/class/prj`), the accelerometer platform and five sensor drivers, the TV-system
IOMMU binder, a physical-memory remapper, the RTC clock unit, the I2C and S/PDIF drivers, an amplifier codec
and a fake power-supply driver.

## Step 3: dump the data with gdb

Before touching a decompiler we let gdb print every global and static of every vendor file, with its DWARF
type and initial value. That is 131 files and zero unresolved symbols.

This sounds dull and is the most valuable single step. Clock drivers, pin controllers and codec drivers are
mostly tables. Printing them with real types gives you, for example, all 185 clock definitions of the H713
clock unit with their register offsets, shifts and widths, for free and without guessing.

## Step 4: decompile with Ghidra

We used Ghidra 12.2 (the official release, checksum verified) to decompile the vendor functions, one output
file per vendor source file, in the vendor's own line order. Final count: **135 files, 2,121 of 2,121
functions**.

Two traps on this particular kernel cost us a day and are worth knowing about if you try the same on another
ARM32 kernel built with function tracing:

| Trap | Symptom | Fix |
|---|---|---|
| The "Non-Returning Functions - Discovered" analyser marks `__gnu_mcount_nc` (the ftrace hook) as never returning | every function body is cut off after its first line | disable that analyser with a pre-script before analysis |
| The mcount call at the top of each function makes the decompiler believe `r0`-`r3` and `lr` are clobbered | parameters turn into garbage `unaff_` / `extraout_` variables | NOP the 41,160 `str lr,[sp,#-4]!; bl __gnu_mcount_nc` pairs in memory (project opened read-only) |

Practicalities: Ghidra 12.2 reads `GHIDRA_HEADLESS_MAXMEM`, not `MAXMEM`. With the 2 GB default it ran out of
memory after 90 minutes; with 15 GB the full analysis took about 45 minutes and the decompile about 5.

What remained was the usual decompiler noise: about 341 leftover `extraout_`/`unaff_` variables, and globals
reached through literal pools shown as `DAT_xxxx` instead of their names. A small script resolved the literal
pools back to symbol names.

## Step 5: rewrite as readable C

Decompiler output is not source. It has the right logic in the wrong shape: no macros, no inline helpers,
casts everywhere. Each driver was rewritten by hand (and, for several of the larger ones, by an agent whose
work we re-checked) from four inputs:

1. the DWARF types and struct layouts,
2. the gdb data dump (tables and initial values),
3. the Ghidra decompile with literal pools resolved,
4. the ARM disassembly, for the spots where the decompiler is weakest: tail calls, allocation sizes, the exact
   string arguments, and functions that return through odd paths.

The rule was **behaviour identical to stock, bugs included**. Every vendor defect we found is kept and marked
`VENDOR BUG:` in a comment, so the reconstruction stays a faithful reference. Where the stock code had one
1,000-line probe function, we split it into helpers with the same logic and the same order.

Struct layouts are pinned with `BUILD_BUG_ON`s against the DWARF offsets and sizes. If our rewrite gets a
field or a padding byte wrong, it does not compile.

## Step 6: prove it by compiling against the stock kernel

The check that keeps us honest is the same build kit we use for our own stock-kernel modules (see
[stock-kernel-modules.md](stock-kernel-modules.md)): the vendor's exact config, its embedded headers, and a
`Module.symvers` regenerated from the 10,290 CRCs in the stock kernel.

Each reconstructed driver is built as a module against that kit. Then every kernel symbol it imports is
compared with the CRC the stock kernel exports for it. A CRC encodes the symbol's full type signature, so a
wrong prototype or a wrong struct shows up as a mismatch.

Results, per driver, are in the table below. Every reconstruction reached a full match.

These modules are **compile-only**. The built-in driver already owns the hardware and, for the projector
driver, the `prj` class name. Loading a second copy would fight it. The point is to have readable,
verified source for reference and for the mainline port.

## The drivers, one by one

| Driver | What it does on the HY450 | Symbols matched |
|---|---|---|
| `pwm_fan.c` | the `/sys/class/prj` projector control driver: fan PWM, tachometer watchdog, lamp/fan power line, backlight and battery stubs, GPIOs | 73/73 |
| `motor-control.c` | focus stepper motor (4-phase on PH4-PH7, end stop on PH14) | 48/48 |
| `gsensor_platform.c` | `prj343x`, the accelerometer hub behind keystone: tilt, sway, calibration | 19/19 |
| `stk83xx` (vendor parts) | STK8BA53 accelerometer additions: tilt angle, movement, calibration, SC7A20 support | built on the public Sensortek driver |
| `kxtj3`, `lsm6dsr`, `lsm6dsv`, `icm4260x` | alternative accelerometers for other boards; probe picks whichever is fitted | 0 mismatches |
| `mipsloader.c` | takes over the display MIPS coprocessor that U-Boot started; `/dev/mipsloader` | 36/36 |
| `sunxi_tvsystem_iommu_driver.c` | binds the TV capture and display blocks to the IOMMU, nothing else | 6/6 |
| `sunxi-remap.c` | `/dev/sunxi_memremap`, maps any physical range a caller asks for | 19/19 |
| `sunxi-ir-dev.c` + keymaps | infrared receiver, IR wake-up replay | 64/64 |
| `sunxi-keyboard.c` | front-panel power key and LRADC keys | 62/62 |
| `sun50iw12-codec.c` | the internal audio codec and speaker amplifier enable | 56/56 |
| `sunxi-simple-card.c` | HDMI audio card glue | 39/39 |
| `sunxi-owa.c` | S/PDIF ("OWA") output | 59/59 |
| `ntp8918.c` | NeoFidelity amplifier codec; built in but not used on this board | 19/19 |
| `ccu-sun50iw12.c`, `-r.c`, `-rtc.c` | the clock units (139 + RTC clocks) | 18/18, 11/11, built |
| `pinctrl-sun50iw12.c`, `-r.c` | pin controllers (132 + 21 pins) | 11/11, 6/6 |
| `sunxi_thermal.c` | temperature sensors and their efuse calibration | 28/28 |
| `sun50i-cpufreq-nvmem.c` | picks the CPU operating-point column from the chip's speed bin | 31/31 |
| `twi-sunxi.c` | I2C controller (the accelerometer bus) | 81/81 |
| `sunxi_nsi.c` | memory-bus QoS | 54/54 |
| `sunxi-smc.c` | `/dev/sunxi_smc`, secure-monitor register reads | 17/17 |
| `sunxi-hci.c` | USB host PHY calibration | 57/57 |
| `sunxi-ephy.c` | Ethernet PHY trim (Ethernet is disabled on the HY450) | 21/21 |
| `virtual_power.c` | fake power supplies; only a permanent "AC adapter" is used | 11/11 |

The clock and pin tables were also checked field by field against the stock `vmlinux` with a gdb comparer:
184 clock objects identical, pin tables identical.

### Which ones are the "projector" drivers

If you only care about what makes this a projector rather than a TV box:

- **Display pipeline.** The picture is produced by a separate MIPS coprocessor running its own firmware.
  `mipsloader` only takes it over from U-Boot (clocks, reset, power-down, the panel parameters from the kernel
  command line). The TV-system IOMMU driver exists only so the capture and display blocks get attached to the
  IOMMU. The heavy display and decoder code is in loadable modules without debug info (see below).
- **Keystone.** The accelerometer (`stk83xx` plus the `prj343x` hub) reports tilt. The actual warp is done on
  the GPU by SurfaceFlinger, not in the kernel.
- **Focus.** `motor-control` drives the stepper; there is no autofocus hardware on this model.
- **Fan and lamp.** `pwm_fan.c`, whose findings fill the next section.
- **IR, keys, audio.** `sunxi-ir-dev`, `sunxi-keyboard`, `sun50iw12-codec`.

## What the drivers told us

This is the part that paid for the effort. Several user-visible mysteries turned out to be one line of vendor
code each.

### Reading `bl_duty` reboots the projector

`/sys/class/prj/bl_duty` is world-writable, and simply *reading* it reboots the device. The reconstruction
shows why: the HY450 device tree has no backlight entries, so the driver's backlight array pointer stays NULL.
The read handler indexes it anyway and dereferences NULL plus a small offset. The kernel is configured with
`panic_on_oops=1`, so the oops becomes a panic, and the panic timeout becomes a reboot.

The write handler does the same. Our hot-fix module now returns `ENODEV` for both (see
[stock-kernel-modules.md](stock-kernel-modules.md)).

### Unchecked indexes

`fanid` and `blid` accept any number and store it. `speedlevel`, `name` and `bl_duty` then use that number to
index the fan, PWM and backlight arrays without a bounds check, which is an out-of-bounds kernel pointer use.
As a bonus, *reading* `fanid` and `blid` returns the number of fans and backlights, not the selected index,
which had confused everyone who tried to script the fan.

### No temperature control: `ntc_num = 0`

The driver has a full thermistor loop: a fan curve, a high-temperature mode, a shutdown state. On the HY450 it
never runs, because the device tree sets `ntc_num = 0`. There is no thermistor. The fan duty comes from a fixed
table by "mode": modes 0-3 give 75/75/100/100 %, mode 4 (dozing) touches only the backlights, mode 5 leaves
the outputs alone. The initial mode comes from the kernel command line.

That matched what we had measured: the fan sits at about 2,440 rpm whatever you write, and changing the duty
changes nothing because the PWM line does not reach the fan. Software fan control on this model is a hardware
problem. More in [hardware.md](hardware.md).

### The fan stall guard

The only thermal protection the projector has is a stall check. Every second the driver counts tachometer
pulses (rpm = pulses x 15). Below 1,000 rpm for more than 8 seconds, it:

1. appends "fan error,shutdown" to `/sdcard/error.txt`, from the kernel, and then keeps appending it every
   second because the counter never resets;
2. before Android has finished booting: powers the device off;
3. after boot: only sends a `FAN_STATE=RPM_ERR` uevent. The framework turns that into a broadcast whose
   receiver is disabled on our firmware. So after boot, a stalled fan is logged and otherwise ignored.

Writing `fan2power=0` cuts the shared lamp and fan rail and also pauses the stall check. That is exactly how
the vendor's screen-off screensaver turns the lamp off without tripping the watchdog. Early in the project we
believed `fan2power=0` would power the unit off and even blocked it; the reconstruction corrected us.

### The accelerometer interrupt storm

Not strictly a reconstruction finding, but the same investigation. At idle, the CPU spent 48 % of its time at
its top clock. The cause was the STK8BA53 accelerometer:

| Register | Vendor value | Meaning |
|---|---|---|
| 0x10 | 0x09 | about 31 Hz sample rate |
| 0x17 | 0x10 | data-ready interrupt on |
| 0x20 | 0x01 | INT1 active-high |
| 0x21 | 0x00 | not latched |

The interrupt line is configured as a level-triggered GPIO interrupt. With the pin idling at the level that
counts as "asserted", the kernel saw about **759 interrupts per second**, with the handler worker at about 12 %
CPU and the frequency governor at about 10 %.

Setting register 0x20 to 0 (INT1 active-low) while keeping data-ready on brought it to **31 per second, one per
sample**, with CPU busy at idle dropping from 13 % to 9 %, and keystone tilt still live. Turning data-ready off
entirely gives zero interrupts but freezes the tilt readings, which breaks auto keystone. Our Magisk module
applies the fix at boot and re-checks it every minute.

### The kernel holds a file open on `/oem`

The accelerometer driver calibrates into `/oem/sensor_calib`, and 8 seconds after probe it opens
`/oem/gsensor_data` read-write, retrying every 8 seconds until it succeeds, and then **keeps it open forever**.
That is almost certainly the invisible holder behind a one-off "device busy" when we remounted `/oem`
read-only after our OTA.

Worse: if the read-only remount wins that race, the failed open leaves an error pointer that later code checks
only for NULL. Running the vendor calibration or even reading the accelerometer's `angle_set` file would then
oops the kernel. The fix on our list is to bind-mount writable copies of both files before the 8-second mark.

### Phantom sensors

Measured read-only on the device: besides the real STK8BA53, the drivers for **kxtj3 and lsm6dsr are bound with
no chip present**. kxtj3's probe fails, frees its data, but returns success, so on every system resume it
writes a byte into freed memory. It also opens `/oem/gsensor_data` on its own timer, with no error check.
lsm6dsr cannot be unbound safely either: its remove path destroys a workqueue that was never created. Since the
projector does not normally suspend, these stay latent. We left them alone.

### More from the rest of the drivers

- **Focus motor.** Commands are `(cmd << 8) | flags | steps` into a 20-entry queue. Commands 1/2 and 8/9 both
  respect the end stop; the difference is busy-wait versus sleeping step delays. (Our earlier notes said 8/9
  ignored the end stop. They don't. The real bypasses are `motor_ctrl_no_limit` and `motor_ctrl_time`.)
  Vendor bugs: the queue-full check never fires, so the 20th command wipes the queue; command 7 makes the
  worker poll forever; delays are not range-checked, so a writer can busy-wait a CPU for a long time.
- **`/dev/sunxi_memremap`.** A `MAP` ioctl remaps any physical range the caller names, with no checks. On stock
  the node is mode 0777, so every app had all of RAM. See [security-findings.md](security-findings.md).
- **`/dev/sunxi_smc`.** Reads up to 10 words from any physical address through the secure monitor. Also no
  checks, also world-accessible on stock.
- **Front panel.** The kernel has no short/long-press logic for the power key; Android times it. A sysfs file
  for the factory key test is 0777. More than 10 keys would overflow a fixed array; the key count is 13 in one
  place and overwrites the stack canary.
- **IR.** All raw decoders are on. IR wake-up works by reading a frame the standby firmware stored in an RTC
  register and replaying the matching key. There is **no IR factory-reset logic in the kernel**; that lives in
  a user-space key layout.
- **Audio codec.** The kernel has no EQ, DRC or high-pass filter; the device tree flags for them are parsed and
  ignored, so all sound shaping lives in the audio HAL. We measured the speaker volume register at step 26
  (-7.5 dB) and the digital volume at 0 dB, so there is up to 7.5 dB of analog headroom (untested for
  distortion or speaker safety). The amplifier enable stays off after resume until the HAL toggles it again.
- **Thermal calibration.** The H713 keeps its sensor calibration as a packed 12-bit efuse field. On our chip it
  reads a factory temperature of 31.2 °C and two sensor values. The mainline H713 patch series reads the
  calibration from a different efuse offset, which is zero on our chip, so its calibration would find no data
  on an HY450. That is worth raising upstream (effect on their driver not checked).
- **CPU speed bin.** The OPP column key is built from the chip ID and a 4-bit bin; ours is `0x000a0040`, which
  selects 1416 MHz at 1.06 V and 1512 MHz at 1.10 V. This explains why 1296 and 1392 MHz are never offered.
- **Clocks and pins.** Compared with the mainline patch series, the vendor clock driver differs in several
  places (PLL post-dividers, some parents and widths, a swapped S/PDIF register pair, some gate bits, pin
  names). We list them as leads, not bugs: mainline boards run, so a difference can be a measured choice. One
  (an interrupt mux value) was already fixed in mainline.
- **Latent allocation bugs** in `pwm_fan.c` (4 bytes per element where a struct is needed) are harmless today
  only because of slab alignment on ARM32.

The full list with every vendor bug is in [`../docs/vendor-driver-source.md`](../docs/vendor-driver-source.md).

## Loadable modules without debug info

The display/decoder module, the Cedar video engine, the Google VP9/AV1 engine, the TV register and mailbox
drivers and the Mali GPU driver are loadable modules, and those *were* stripped of DWARF. They still have
their symbol tables, so names are known but types are not.

We analysed those with plain disassembly: the ioctl switch tables, the `mmap` handlers and the probe code.
Highlights:

- Four TV and display nodes (`hidtvreg`, `cpu_comm`, `demux`, plus `sunxi_memremap` from above) were mode 0777
  and could map physical memory. The Cedar video engine's `mmap` checks the offset but maps whatever length the
  caller asks for, which also reaches all of RAM.
- The video engine's frequency ioctl accepts 100-900 MHz with no voltage change, beyond the 600 MHz the device
  tree allows.
- A mailbox ioctl with a bad mode argument spins the kernel forever.
- Stock Mali `r20p0` has none of the later security fixes. That story continues in
  [gpu-drivers.md](gpu-drivers.md).

Details: [`../re/drivers-tv/REPORT.md`](../re/drivers-tv/REPORT.md),
[`../re/kernel/REPORT.md`](../re/kernel/REPORT.md),
[`../re/mali-kernel/REPORT.md`](../re/mali-kernel/REPORT.md).

## Apps, framework and native libraries

The kernel is only half the projector. Keystone, focus keys, the power button and the fan alerts are all
handled in Java and in a few native libraries. Our toolbox there:

| Layer | Tool | What we did with it |
|---|---|---|
| APKs and framework jars | jadx 1.5.7 | decompiled the vendor apps and the July `services.jar`, diffed against the February build and against AOSP |
| Firmware versions | our own tree and text diff scripts | full old/new file diff of the vendor update, then decompile and diff only what changed |
| Native libraries | objdump / disassembly | `libsurfaceflinger`, the audio HAL, the GPU userspace driver |
| HIDL services | interface recovery from the client stubs | the TV server's method codes for picture settings and HDMI |
| SELinux | our own offline CIL query scripts | "can domain X do Y on type Z" without the device and without setools |

What came out of that, briefly:

- **Keystone** is a one-way binder call to SurfaceFlinger, transaction 1050, with 8 floats: the inward inset of
  each corner in thousandths, in the order left-bottom, left-top, right-top, right-bottom. The vendor HAL's
  `IDisplayConfig` has no keystone method at all. Disassembly of `libsurfaceflinger` showed that SurfaceFlinger
  itself writes the 8 values to `persist.display.keystone_*` properties and reads them back at boot, so manual
  keystone survives a reboot without any app help.
- **Auto keystone** is a pitch-only pinhole model in `PhoneWindowManager`, gated by a property that is off on
  our unit. The init-angle screen writes a calibration offset that our unit never had.
- **Focus keys** go to the motor driver through the encoding described above.
- **The power key** short press starts whatever activity a property names. On our firmware that was the
  disabled `closedialog` app, so the short press did nothing. Our Guard app now owns that property.
- **The screen-off screensaver** cuts the lamp and fan through `fan2power=0`, which the kernel reconstruction
  showed to be safe.
- **Unprotected broadcasts** in `PhoneWindowManager` let any app start a root copy job or cut the fan.
  [security-findings.md](security-findings.md) has the details.
- **The GPU userspace driver** was disassembled to list every kernel call it makes and the version handshake it
  expects. That analysis is the foundation of [gpu-drivers.md](gpu-drivers.md).

The vendor apps and framework findings are written up in [`../docs/reverse-engineering.md`](../docs/reverse-engineering.md),
[`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md) and
[`../re/guard2/REPORT.md`](../re/guard2/REPORT.md).

## What is published and what is held back

Published in this repo:

- every script we used, in [`../re/vendor-drivers/`](../re/vendor-drivers/) (inventory, scoring, gdb dumps,
  Ghidra import and decompile drivers, the literal-pool resolver, per-driver disassembly helpers, build tests);
- the findings, on this page and in [`../docs/vendor-driver-source.md`](../docs/vendor-driver-source.md);
- the kernel build kit that the verification uses, in [`../mods/kernel/`](../mods/kernel/).

Held back for now: **the reconstructed driver sources themselves**, and of course the raw decompiler output.
The kernel is GPL-2.0 and the vendor was obliged to publish these drivers, which in principle makes a
reconstruction publishable under the same licence. But they were derived from the vendor's binary and they
mirror its code closely, so we want a proper licence review before we put them out. Decompiled vendor code and
vendor binaries are not in this repo at all and will not be.

If you have the same firmware, the scripts let you reproduce the decompile on your own copy.

## Limits and open ends

- Vendor edits to ordinary (non-sunxi) kernel files are not mapped yet. One lead: a `success_walk_trace` hook in
  `fs/namei.c`.
- Two vendor headers (clock numbers, pin bank descriptions) were not reconstructed; the public ones are close
  enough to build against.
- The clock and pin differences against mainline are leads to check, not confirmed bugs.
- The phantom accelerometers and the `/oem` file holder are documented but not fixed.
- None of this updates the stock kernel. Readable source of 136 files does not make the other 2,200 files of a
  5.4.99 kernel any less end-of-life. For a modern kernel, see [mainline-linux.md](mainline-linux.md); the
  findings above feed directly into our HY450 board profile there.

## Raw notes and sources

- [`../docs/vendor-driver-source.md`](../docs/vendor-driver-source.md): the full driver-by-driver notes,
  including every `VENDOR BUG`.
- [`../docs/reverse-engineering.md`](../docs/reverse-engineering.md): live probes, fan, accelerometer storm,
  vendor apps.
- [`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md): bootloader, kernel, vendor services, display
  coprocessor.
- [`../docs/kernel.md`](../docs/kernel.md): what the stock kernel is and what is and isn't possible with it.
- [`../re/vendor-drivers/`](../re/vendor-drivers/): the scripts.
- [`../re/kernel/REPORT.md`](../re/kernel/REPORT.md), [`../re/drivers-tv/REPORT.md`](../re/drivers-tv/REPORT.md),
  [`../re/drivers-misc/REPORT.md`](../re/drivers-misc/REPORT.md): offline reports on the built-in and loadable
  drivers.
- [`../re/guard2/REPORT.md`](../re/guard2/REPORT.md): keystone, lip-sync, picture and HDMI interfaces recovered
  from the apps and native libraries.
- [`../docs/log.md`](../docs/log.md): the dated log of all of the above.

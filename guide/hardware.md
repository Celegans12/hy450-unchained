# Hardware

What is inside the Magcubic HY450, measured on our own unit where we could and taken from teardown photos and other owners where we couldn't. In short: an Allwinner H713-family SoC (marked H716, sold as H716M) with four Cortex-A53 cores and a single-core Mali-G31, 2 GiB of RAM, an AIC8800D80 Wi-Fi/Bluetooth chip, a 4.5" LCD lit by a hard-driven white LED, one fixed-speed blower, and a mainboard that is electrically almost an HY310 with more memory.

Values marked "measured" come from our unit running the vendor's July 2025 firmware (build 20250731), measured in December 2026.

## Contents

- [At a glance](#at-a-glance)
- [The SoC: H713, H716 or H716M?](#the-soc-h713-h716-or-h716m)
- [CPU: clocks and voltages](#cpu-clocks-and-voltages)
- [GPU and video engine](#gpu-and-video-engine)
- [Memory and storage](#memory-and-storage)
- [The mainboard](#the-mainboard)
- [Wi-Fi and Bluetooth](#wi-fi-and-bluetooth)
- [Optics: panel, LED and polariser](#optics-panel-led-and-polariser)
- [Sensors: keystone and focus](#sensors-keystone-and-focus)
- [Remote, IR and buttons](#remote-ir-and-buttons)
- [Audio](#audio)
- [Ports](#ports)
- [Power draw](#power-draw)
- [Noise](#noise)
- [Thermals and throttling](#thermals-and-throttling)
- [Which HY450 do you have?](#which-hy450-do-you-have)
- [Overclocking: what we found and why we won't](#overclocking-what-we-found-and-why-we-wont)
- [Safety rules](#safety-rules)
- [Raw notes and sources](#raw-notes-and-sources)

## At a glance

| Part | What we found |
|---|---|
| SoC | Allwinner H713 family, package marked **H716**, firmware calls it **H716M**, platform **sun50iw12p1** |
| Board name in firmware | `h716m-tuna_p3` |
| CPU | 4 × Cortex-A53, 672 to 1,512 MHz, 1.10 V at the top (measured) |
| GPU | Mali-G31, 1 core, fixed at 700 MHz, 0.96 V (measured) |
| Video engine | 432 MHz (measured) |
| RAM | 2 GiB, two Samsung chips; about 1.3 GB free after boot |
| Storage | eMMC, 29 GB usable |
| Mainboard | silkscreen **HY450_QZ713_V1** |
| Wi-Fi / BT | **AIC8800D80** on SDIO, Bluetooth over UART; Wi-Fi 6, 1 × 1 |
| Panel | 4.5" LCD, 40-pin, Z4451080 family |
| Light source | white LED on a driver with a 3296 trimmer, on the PSU board |
| Fan | one 12 V blower, EASTRUI DB10033L12L-P, fixed speed |
| Sensors | accelerometer for keystone, stepper motor for focus; no autofocus |
| OS | Android 11, 32-bit kernel 5.4.99 and 32-bit userspace |
| Noise | 47.2 dB (review figure) |

## The SoC: H713, H716 or H716M?

All three names refer to our chip, which is why the internet is confused.

- **H713** is the family name the community uses for this generation of Allwinner projector SoCs. Kernel and device tree call it **sun50iw12** (`ro.hardware=sun50iw12p1`).
- The package on our mainboard is printed **H716**.
- The firmware and its image names call it **H716M** (board `h716m-tuna_p3`).
- Measured chip ID values: chiptype 0x40, batch 0x18600001, secure mode "normal" (secure boot **not** fused). Community tools report the FEL ID as 0x1860; one project on a different board reported 0x1855.

It is **not** the H726. The H726 (sun50iw15, platform "hermes") is the newer chip that Magcubic moved to in 2025-2026, running Android 14. Several firmware sites label images wrongly in both directions; one "HY450 H726" image online turned out to be exactly our H713 build. Check the board name inside an image, never the label on the download page.

Some later H713 board revisions reportedly have secure boot fused, which makes them impossible to reflash with unsigned bootloaders. Ours is not fused: an unsigned boot0 boots.

## CPU: clocks and voltages

Four Cortex-A53 cores. The hardware is 64-bit; the vendor runs a 32-bit (armv7l) kernel and userspace on it, which costs some performance and rules out modern 64-bit-only apps.

Measured operating points (2026-12-02, `vdd_cpu` regulator, allowed range 0.81 to 1.16 V):

| Frequency | Voltage | Notes |
|---|---|---|
| 672 MHz | | lowest; our screensaver cool-down caps here |
| 792 MHz | | |
| 1,008 MHz | | |
| 1,104 MHz | | idle sits at 1,104 to 1,200 MHz |
| 1,200 MHz | 0.96 V | |
| 1,320 MHz | 1.00 V | |
| 1,416 MHz | 1.06 V | |
| **1,512 MHz** | **1.10 V** | top step, measured under a 4-core load |
| 1,296 / 1,392 MHz | 0 µV in the table | present but **not offered** by cpufreq |

Empty voltage cells: not recorded in our measurement.

- Governor: schedutil (ondemand and performance are also available).
- When we started, the CPU spent 48 % of idle time at 1,512 MHz. The cause was an accelerometer interrupt storm (about 759 interrupts per second from a wrong interrupt polarity), not real work. Fixing the polarity brought it to 31 per second and idle CPU load from 13 % to 9 %. See [Sensors](#sensors-keystone-and-focus).
- The mainline Linux project found that the vendor's voltage table parser can leave some frequencies with 0 µV. On our unit the two affected entries (1,296 and 1,392 MHz) are simply not offered, and 1,512 MHz has a proper 1.10 V. So that particular problem doesn't apply here.

## GPU and video engine

| Item | Value (measured) |
|---|---|
| GPU | Mali-G31, 1 core (core mask 0x1) |
| Stock driver | r20p0, user-kernel interface 11.17 |
| Speed bin | `0x000a0040` → usable points 174 / 232 / 348 / **700 MHz**, all at 0.96 V |
| Running at | fixed 700 MHz (PLL reads 696 MHz), DVFS off |
| Video engine (VE) | 432 MHz |

The GPU never changes clock. That sounds wasteful, but the GPU is suspended more than 99 % of the time at idle, so we left it alone. Video decoding is done by a separate fixed-function video engine plus dedicated VP9/AV1 blocks, not by the GPU.

The other speed points in the device tree (150/200/300/600 MHz) are rejected for our bin. That matters if you build your own kernel: the mainline device tree for these boards runs the GPU at 600 MHz, below our stock 700.

## Memory and storage

- **RAM:** 2 GiB across two Samsung (SEC) DRAM chips. About 1.3 GB is available right after boot. The bootloader's DRAM parameters (para1 0x1104, para2 for 2 GiB) are the only DRAM difference from the HY310, which has 1 GiB. The device tree points to a DRAM clock of 792 MHz (an inference from a device-tree comparison; another H713 board runs 624 MHz).
- **Storage:** eMMC (`mmcblk0`), 29 GB usable. No separate eMMC hardware boot partitions are used; everything lives in the user area.
- **Partitioning:** A/B slots. The second slot is empty from the factory. That is why we tell everyone never to switch slots by hand.
- **No SD card slot.**

## The mainboard

From teardown photos of our unit:

- Silkscreen **HY450_QZ713_V1**.
- SoC marked H716, two Samsung DRAM chips, AIC8800 Wi-Fi module.
- Connectors include **FAN** and **MOTO** (focus motor).
- SoC and DRAM are bare and flat, with no heatsink. A small stick-on heatsink fits if the lid clearance allows (see [cooling-and-fan.md](cooling-and-fan.md)).
- The board is cooled passively and sits outside the blower's airflow.

**HY450 versus HY310.** Comparing our firmware with the mainline Linux project's HY310 support, the two are electrically almost the same: identical display firmware (`display.bin`), identical picture-tuning (TSE) files, identical panel timing, and the same pins for the fan (power PB5, tach PH17), the focus motor (PH4 to PH7, end-stop PH14), the IR receiver (PL9) and Wi-Fi (PM0, PM1). The differences are 2 GiB of RAM instead of 1 GiB and a different accelerometer. That is good news for anyone porting mainline Linux: the HY450 is a small delta on a supported board. It is still untested on real hardware.

**Phantom drivers.** The kernel also binds drivers for two accelerometers that are not fitted (a KXTJ3 and an LSM6DSR). The KXTJ3 one then writes into freed memory on every system resume. A good example of a vendor device tree that lists every part they ever bought.

## Wi-Fi and Bluetooth

An **AIC8800D80** on SDIO (IDs c8a1:0082 and c8a1:0182), with Bluetooth on a UART at 1.5 Mbaud. Wi-Fi 6, single stream. Our unit linked at 286 Mbit/s on a 40 MHz channel; the SDIO bus (4-bit, 50 MHz, 3.3 V) caps real throughput at about 200 Mbit/s anyway. Everything about drivers, firmware, MAC addresses and security is on [wireless.md](wireless.md).

## Optics: panel, LED and polariser

- **Panel:** 4.5" LCD, 40-pin flex. Spare part numbers seen on AliExpress: **Z4451080 -V01 / -V06** and **Z4451080P -V09** (4PDA #97, #103). The flex latch is fragile; a folded piece of plastic film works as a shim (#19, #23).
- **Display pipeline:** the panel is driven through a small MIPS display processor loaded with a vendor firmware blob (`display.bin`). The UI renders at 1,920 × 1,080 (keystone corner coordinates go to 1,920 × 1,051). We have not confirmed the panel's native resolution ourselves.
- **LED:** one white LED on a heatsink, cooled by the blower. Its driver is on the power supply board, with a blue multi-turn trimmer (3296 type) next to an "LED+" marking. That trimmer sets the LED current. The menu "Lamp" setting does not change it (we tested). Some owners report LEDs that failed outright (4PDA #138 to #141).
- **Heat glass with polariser:** between LED and LCD sits heat-insulation glass with an iodine-PVA polariser film. It absorbs about 55 to 60 % of the light and is the part that develops the yellow/brown spots.

Turning the LED down is the most important thing you can do for this projector. The full story and the procedure are on [brightness-and-screen-burn.md](brightness-and-screen-burn.md).

- **Light path:** not sealed. Dust gets onto the panel and shows up as small dark spots.
- **Focus drift:** the focus wanders during the first ~10 minutes while the optics warm up.
- **Temperature sensing:** none. The driver's LED and LCD temperature files read a constant 99.

## Sensors: keystone and focus

**Accelerometer (keystone).** Used for automatic keystone correction, which estimates the projector's pitch.

- The kernel driver is `stk83xx` for a Sensortek **STK8BA53** at I2C address 1-0018. The chip ID it reads, 0x87, is what the mainline project matches to the STK8BA58 used in the HY320. Either way, it is a Sensortek part, and different from the SC7A20 on the HY310.
- A vendor platform device (`prj343x`) turns the readings into tilt angle and movement events.
- **The interrupt storm:** the vendor configured the interrupt pin as active-high while the kernel treats it as a level-triggered line that idles low. Result: about 759 interrupts per second, around 12 % CPU in one kernel thread and the CPU sitting at top clock. Setting the pin to active-low (register 0x20 = 0) gives one interrupt per sample (31 per second) and keystone keeps working. Our module applies this at every boot.
- Calibration is saved to the `/oem` partition by the kernel itself.
- Keystone corrections persist in vendor properties across reboots. Auto keystone is off on our unit.

**Focus motor.** A 4-phase stepper on pins PH4 to PH7 with an end-stop on PH14, driven through an 8-step table. Focus is manual (remote keys). **There is no autofocus on the HY450**: the vendor's autofocus code needs a camera, and there is none. The driver has commands that bypass the end-stop; don't use them unless you enjoy grinding gears.

**Not present:** no camera, no temperature sensors at the LED or LCD, no status LEDs in the device tree.

## Remote, IR and buttons

- **IR receiver** on PL9 (NEC protocol), handled by the kernel's sunxi IR driver.
- **Power-on by IR** is handled by the AR100, a small always-on coprocessor. Its wake table holds up to 64 remote codes; 19 are used. That also means "power off" is not fully off: the AR100 stays awake to listen for the remote.
- The supplied remote talks **Bluetooth LE** once Android is up.
- **Front-panel buttons** are read through the SoC's ADC keys.

**Warning, in bold because it bites people:** pressing HOME or VOL+ on the remote three times within three seconds while the projector is starting makes the bootloader **factory-reset the unit and wipe all your data**. Some forum guides suggest exactly this to reach recovery or FEL mode. Don't.

## Audio

- Speaker output is the SoC's built-in codec (line out) plus an amplifier switched by a GPIO.
- The kernel contains a driver for a NeoFidelity NTP8918 amplifier, but it is not used on the HY450 (no device-tree node).
- Measured analog speaker volume: −7.5 dB of the codec's 0 dB maximum, with digital volume at 0 dB. So there is up to 7.5 dB of analog headroom. We have not tested whether the speaker survives it.
- USB audio output: the driver and audio HAL are present, but the vendor left the policy line commented out.
- A Bluetooth speaker mode exists. It turns Wi-Fi off and can switch the fan off.

## Ports

What our sources confirm:

| Port | Notes |
|---|---|
| HDMI input | handled by the vendor TV input service; no automatic source switching in stock firmware |
| USB-A | USB host. Large USB drives may need a powered hub (4PDA #13, #110). For FEL/fastboot recovery you need a **USB-A to USB-A** data cable |
| Reset pinhole | held while powering on to enter FEL (USB recovery) mode; on the closely related HY310 it sits near the HDMI port |
| Power | mains inlet; the power supply is inside the case |

There is no Ethernet and no SD card slot. Whether HDMI-CEC is wired we haven't checked yet.

## Power draw

| Situation | Wall power | Source |
|---|---|---|
| HY450, stock | not measured by us yet | |
| HY450 after the trimmer cut | about 72 W (community target, ≈ −30 % brightness) | 4PDA #92, #70 |
| One owner's cut | 120 W → 100 W | 4PDA #134 |
| HY450C, stock | about 111 W | review figure |

Most of that power goes into the LED and comes back out as heat. The SoC, at a few watts, is a minor player. If you have a wattmeter, measuring a stock HY450 would fill a gap in this table.

## Noise

One blower at a fixed speed. Reviews measured 47.2 dB for the HY450 (Smart Home Hookup, 2024) and over 50 dB for the HY450C (laurentwillen, 2026). The pitch never changes because the speed never changes. Details and quieting options in [cooling-and-fan.md](cooling-and-fan.md).

## Thermals and throttling

Thermal zones (measured):

| Zone | Policy | Trip points |
|---|---|---|
| CPU (`cpu_thermal_zone`) | power_allocator | 80 °C: control starts. 105 °C: control target. 115 °C: critical |
| GPU (`gpu_thermal_zone`) | step_wise | no trips of its own |

Cooling devices: `thermal-cpufreq-0` (CPU, 7 steps) and `thermal-devfreq-0` (GPU, 3 steps). **The fan is not a cooling device**; nothing in the thermal system can touch it.

How to read this: the power allocator wakes up at 80 °C but aims to hold the chip at 105 °C. In practice clocks don't drop until the chip gets close to 105 °C. Our earlier notes described the 80 °C trip as "nothing bound" and 105 °C as the point where throttling starts; that is the practical effect. The trips are writable at runtime. For comparison, mainline Linux on these boards uses passive trips at 75 and 85 °C.

Measured temperatures:

| Situation | CPU | GPU |
|---|---|---|
| Idle, launcher | 60 to 69.5 °C | 67 to 68.7 °C |
| Short 4-core burst (7 s) | 65.5 °C | |
| Picture off (screensaver), after 7.9 h uptime | 78.1 °C | 75.6 °C |
| Video and live TV after heat soak | 80 to 87 °C | |
| Community, stock, HDMI or video playback | 87 to 92 °C | |

The board heats up most when the picture is off. The screensaver switches the LED and the fan off together (they share one switch), and the passive board then sits in a closed box with no airflow. Our module caps the CPU at 672 MHz while the screensaver runs, which slows the rise, but the heat now comes from the board itself, not from CPU work.

Fixes and their measured effect (SoC heatsink about −10 °C, a 92 mm top fan to below 50 °C) are on [cooling-and-fan.md](cooling-and-fan.md).

## Which HY450 do you have?

The "HY450" name covers several devices, and Magcubic is not shy about reusing names across chips.

| Variant | What we know |
|---|---|
| **HY450** (ours) | H713-family SoC marked H716, Android 11, board `h716m-tuna_p3`, mainboard HY450_QZ713_V1 |
| **HY450C** | Brighter, louder, runs autofocus at every power-on, less dust-proof (4PDA #127). LED trimmer is in a different place. An H726 / Android 14 build for the HY450C exists, so at least some HY450C units are on the newer chip |
| **HY450 Max** | Throw ratio 1.0:1, replaceable foam filter around the lens (#116). The image we examined is H726 / Android 14; another project reports a retail unit as H713. Either both exist under that name or one label is wrong |
| **HY450 Pro** | Mentioned on forums only |
| Unbranded copies | Sold on Ozon and elsewhere |

How to check yours:

1. Enable developer options (About → click "Device model" five times) and connect with `adb`.
2. `getprop ro.hardware` should say `sun50iw12p1`. H726 units report the newer sun50iw15 platform instead.
3. The Android version is 11 on H713 units; H726 units run Android 14.
4. The firmware's board name should be `h716m-tuna_p3`. **Never flash an image for any other board.** Even inside the "tuna_p3" family, a sibling board (HY300 Pro+, `h713_tuna_p3`) has a different panel, a different fan tach pin, a DC focus motor and a different DRAM clock.

## Overclocking: what we found and why we won't

Short version: there is almost nothing to gain and real ways to lose data.

**Headroom on our unit.** Stock already runs 1,512 MHz at 1.10 V. The regulator tops out at 1.16 V. That leaves perhaps 1.6 GHz, about **+6 %**, and that is an estimate. The GPU runs at a fixed 700 MHz at 0.96 V, and we found no evidence of headroom there.

**What others got:**

| Chip | Result | Source |
|---|---|---|
| H618 (same Cortex-A53 cores) | 1,632 MHz @ 1.10 V and 1,704 to 1,752 MHz @ 1.10 to 1.20 V ran, but were "unstable and froze too often". Above 1.10 V the regulator limit also has to be raised | DietPi forum, May 2025 |
| H713 (HY310, mainline Linux) | 1,416 MHz @ 1.10 V **corrupted kernel memory** under tens of minutes of GPU + display load at 78 °C (crash after 40 to 90 s, three times). 1,296 and 1,200 MHz ran clean for 20 to 45 min. The project now caps the CPU at 1,296 MHz | cstenger, patch 0055 |
| H713 GPU "864 MHz" | was a **mislabelled 432 MHz** (a divider the code didn't model). No real G31 overclock on this chip exists | H713 mainline project |
| H700 (Anbernic handhelds) | no overclock reports found | |

The HY310 result is the sobering one: the same chip family failed at a frequency **below** our stock clock, but only under a long, realistic load. A five-minute CPU benchmark would have called it stable.

**Our plan instead:**

- Our own mainline device tree currently runs **below** stock: CPU 1,296 MHz at 1.06 V and GPU 600 MHz (the HY310 values). Step one is to restore our unit's stock points (1,416/1,512 MHz and GPU 700 MHz) with HY450-specific values.
- Validate those with the project's 45-minute GPU + display soak test, not a short CPU load.
- Test only on our own mainline kernel booted from RAM, where the device tree is ours and the eMMC is untouched. Never on the stock firmware.
- Beyond 1,512 MHz, the H618 data says it is unlikely to pay off.

A heatsink is the better investment. It doesn't make the chip faster, but it keeps the stock clocks stable during long sessions.

## Safety rules

Whatever you do with this hardware:

- **Make a full eMMC backup first** (how: [backup-and-recovery.md](backup-and-recovery.md)).
- **Never switch the A/B slot by hand.** Slot B is empty from the factory.
- **Never run `fastboot oem lock`.**
- **Never hand-edit the env partitions** (`env_a`, `env_b`).
- **Only flash images for the board `h716m-tuna_p3`.** Check inside the image, not the file name.
- **Never read or write `/sys/class/prj/bl_duty`.** It crashes the projector.
- **Never press HOME or VOL+ three times while it boots.** It wipes your data.
- **Unplug before opening.** The power supply inside is on mains voltage.

## Raw notes and sources

Our raw wiki notes:

- [../docs/hardware.md](../docs/hardware.md): measurements, teardown, cooling, overclock research.
- [../docs/device.md](../docs/device.md): identity, partitions.
- [../docs/reverse-engineering.md](../docs/reverse-engineering.md): fan, accelerometer storm, focus motor, IR.
- [../docs/vendor-driver-source.md](../docs/vendor-driver-source.md): reconstructed vendor drivers (fan, sensors, motor, audio).
- [../docs/firmware-deep-dive.md](../docs/firmware-deep-dive.md): thermal trips, bootloader findings.
- [../docs/wireless.md](../docs/wireless.md): Wi-Fi and Bluetooth.
- [../docs/community-4pda.md](../docs/community-4pda.md): community reports, variants, spare parts.
- [../docs/log.md](../docs/log.md): dated entries.

Related guide pages: [brightness-and-screen-burn.md](brightness-and-screen-burn.md), [cooling-and-fan.md](cooling-and-fan.md), [wireless.md](wireless.md), [mainline-linux.md](mainline-linux.md), [backup-and-recovery.md](backup-and-recovery.md).

External:

- 4PDA, "Magcubic HY450 [Android]" thread: https://4pda.to/forum/index.php?showtopic=1102310
- well0nez/allwinner-h713-linux (mainline Linux for H713 projectors, HY310 reference): https://github.com/well0nez/allwinner-h713-linux
- DietPi forum, H618 overclocking thread (May 2025): https://dietpi.com/forum/t/orange-pi-zero-3-2w-overclocking-not-working/23367
- YuujiLab/HY300-H713-Research (another H713 board; useful for FEL, not for board details): https://github.com/YuujiLab/HY300-H713-Research
- Noise: Smart Home Hookup (HY450, 2024); laurentwillen (HY450C, 2026).

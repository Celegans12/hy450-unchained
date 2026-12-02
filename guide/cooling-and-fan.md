# Cooling and the fan

The HY450 has one blower fan. It cools the LED and the LCD, runs at a single fixed speed, and cannot be controlled from software. The Android board next to it is cooled passively and gets hot. This page covers what the fan is, how the firmware treats it, why there is no quieter-and-stronger replacement in the same size, and which cooling mods are worth doing, with the numbers other owners reported.

If you only care about the yellow/brown spots, read [brightness-and-screen-burn.md](brightness-and-screen-burn.md) first. Cooling helps there, but less than you would hope.

## Contents

- [Summary](#summary)
- [How air moves through the box](#how-air-moves-through-the-box)
- [The blower](#the-blower)
  - [Label and maker](#label-and-maker)
  - [Datasheet](#datasheet)
  - [How fast it really spins](#how-fast-it-really-spins)
- [How the firmware handles the fan](#how-the-firmware-handles-the-fan)
  - [No speed control](#no-speed-control)
  - [No temperature curve](#no-temperature-curve)
  - [The stall guard](#the-stall-guard)
  - [The shared switch with the LED](#the-shared-switch-with-the-led)
- [Noise](#noise)
- [Replacing the fan](#replacing-the-fan)
  - [Comparison table](#comparison-table)
  - [Conclusion: no quieter-and-stronger drop-in](#conclusion-no-quieter-and-stronger-drop-in)
  - [If you swap anyway](#if-you-swap-anyway)
- [Board and SoC temperatures](#board-and-soc-temperatures)
- [Cooling mods, ranked](#cooling-mods-ranked)
- [What 4PDA owners measured](#what-4pda-owners-measured)
- [SoC heatsink](#soc-heatsink)
- [External fans](#external-fans)
- [Safety](#safety)
- [Raw notes and sources](#raw-notes-and-sources)

## Summary

| Item | Value |
|---|---|
| Fan | one 12 V blower, EASTRUI (Dongrui) **DB10033L12L-P**, DC 12 V 0.38 A |
| Size | 97 × 94 × 33 mm, the standard "10033" / "9733" blower class |
| Wires | 3: power, ground, tachometer |
| Speed | fixed; firmware reports about 2,440 rpm whatever duty you set |
| Software control | none. The PWM line is not wired to the fan |
| Temperature control | none. No thermistor; the fan curve in the device tree never runs |
| Protection | a tachometer stall guard (below 1,000 rpm for more than 8 s) |
| Switching | on the same switch (GPIO PB5) as the LED; the fan can't run on its own |
| What it cools | LCD and LED heatsink. **Not** the Android board |
| Noise | 47.2 dB reported for the HY450, over 50 dB for the HY450C |

## How air moves through the box

As far as the community has traced it (4PDA #81), there are two separate thermal zones:

1. **Optics zone.** The blower pulls air in through the intake, past the LCD stack, and pushes it through the LED heatsink fins and out. The LED is by far the biggest heat source in the projector.
2. **Electronics zone.** The Android mainboard (SoC, DRAM, Wi-Fi) is passively cooled and sits outside the blower's airflow.

That split explains most of what follows. A stronger blower helps the LED and the LCD. It does very little for the CPU temperature. A heatsink or an extra fan near the board does the opposite.

Also worth knowing: the light path is not sealed, so the blower drags dust onto the LCD. More air, more dust, unless you add a filter. And the focus drifts for about the first 10 minutes while the optics warm up. That is thermal expansion, not a fault.

## The blower

### Label and maker

From teardown screenshots of our unit:

- Label: **BRUSHLESS DC FAN DB10033L12L-P**, **DC12V 0.38A**.
- Maker: "Dongguan ... Intelligent Industrial Co., Ltd". We identified it as **EASTRUI**, which is Dongrui Intelligent Industrial Co., Ltd, by comparing with the fan in a sibling model (the HY320 uses an EASTRUI DB7530L12M-F, 12 V 0.30 A, 75 × 75 × 30 mm, 3 wires: red, black, yellow for tach).
- Size class "10033": 97 × 94 × 33 mm. The same frame as the AVC BA10033 and Delta BFB1012 families.
- It blows across the LED heatsink fins.

Our reading of the part number (an inference from two labels, not a published key):

```
DB 10033 L 12 L -P
|  |     | |  |  |
|  |     | |  |  +-- option (the HY320's "-F" probably means tach output)
|  |     | |  +----- speed grade: L = low, M = medium, H = high, S = super
|  |     | +-------- 12 V
|  |     +---------- series letter
|  +---------------- frame size, 97 x 94 x 33 mm
+------------------- DC blower
```

So the HY450 got the **low-speed** version. Cheaper, quieter, weaker. You can guess the rest.

An older note in our wiki said a replacement must be a 5 V fan. That came from the HY310's mainline documentation and is **wrong for the HY450**. Our blower is 12 V, as the label says.

### Datasheet

EASTRUI publishes a datasheet for its 97 × 94 × 33 mm series (catalogue name DB9733*12x; sleeve bearing, PPS frame and impeller, 4-pole brushless motor). Read 2026-12-02:

| Grade | Speed | Current | Power | Airflow | Static pressure | Noise |
|---|---|---|---|---|---|---|
| **12L** (our class) | 3,000 rpm | 0.40 A | 4.8 W | 29.1 CFM | 23.6 mmAq | 43.2 dBA |
| **12M** | 3,500 rpm | 0.63 A | 7.6 W | 33.9 CFM | 32.1 mmAq | 49.8 dBA |
| 12H | 4,000 rpm | 1.10 A | | | | 54.9 dBA |
| 12S | 4,500 rpm | 1.50 A | | | | 57.7 dBA |

Empty cells: not in our extract of the datasheet.

Our label says 0.38 A, close to the 12L's 0.40 A. The 12M gives about **+17 % airflow** and **+36 % static pressure** (the figure that matters when pushing air through dense heatsink fins), at **+6.6 dB** and 0.63 A.

The same maker also sells a "97 × 94 × 33 mm (A series)" (DE9733 * 115/230 L/M/H/S, ball bearing). Those are **mains-voltage EC blowers**. Do not put one on the projector's 12 V fan connector.

A warning about the numbers: EASTRUI's 12L claims 29 CFM at 43 dBA. No reputable maker gets close to that in this size (see the [comparison table](#comparison-table)): Delta's equivalent does 19 CFM at 45 dBA. We think EASTRUI's ratings are about 10 dB optimistic, and that our stock fan is realistically in the 19 to 22 CFM, 45 to 50 dBA class. That is an estimate. Also, CFM figures from different makers are not directly comparable, because they measure differently.

### How fast it really spins

The firmware reports about **2,415 to 2,460 rpm** (`/sys/class/prj/info` shows `fan0_rpm`). The vendor driver computes rpm as tach pulses per second × 15, which assumes 4 pulses per revolution. The mainline Linux project counts the same fan family at about 4,860 rpm, so it is the same fan counted with a different pulses-per-revolution assumption. The datasheet says 3,000 rpm for the 12L. We don't know which count is right, so treat "2,440" as a relative number: it is what the stall guard compares against its 1,000 rpm limit.

## How the firmware handles the fan

We reconstructed the vendor fan driver (`pwm_fan.c`, behind `/sys/class/prj/`) from the stock kernel, so this section is based on the code as well as on live tests.

### No speed control

- The device tree describes a PWM fan: pwm0, 40 µs period (25 kHz), default duty 50.
- The vendor's init script loads a pwm-fan module and writes full speed (`pwm1=255`) to `fan0`/`fan1` hwmon paths. Those paths don't exist on the HY450. The script was written for a two-fan model and nobody adapted it.
- The driver exposes `/sys/class/prj/speedlevel`. We set the duty to 100, 60 and 75 %. The fan stayed at about **2,440 rpm** every time.

The PWM signal is simply not connected to the fan. The speed is fixed in hardware. Software fan control is impossible on this board, so every cooling change is a hardware change.

### No temperature curve

The device tree contains a nice-looking fan curve: 30/40/50/55/60 °C mapped to 70/80/90/95/100 % duty, plus warning and power-off temperatures of 55 and 60 °C. None of it runs. The HY450 device tree sets `ntc_num = 0`, meaning there is no thermistor, so the driver's temperature loop never starts. The driver sets a duty per "mode" instead (75/75/100/100 %), which the fan ignores anyway because PWM isn't wired.

The driver also has `ledtemp` and `lcdtemp` files. Both read 99 at all times. No sensor is connected. The projector has no idea how hot its LED or LCD is.

The fan is also not registered as a Linux thermal cooling device. CPU and GPU throttling (see [hardware.md](hardware.md)) works independently and does not touch the fan.

### The stall guard

The only protection is a tachometer check:

- Every second the driver counts tach pulses.
- If the fan reads below **1,000 rpm** for more than **8 seconds**, the driver logs "fan error,shutdown" to `/sdcard/error.txt` and then:
  - **during boot** (before Android reports boot complete): powers the unit off;
  - **after boot**: sends a `FAN_STATE=RPM_ERR` event, which Android turns into a `com.htc.fanError` broadcast for a vendor app to show a warning. The unit keeps running.

Our older notes said a stalled fan always powers the unit off. The reconstructed driver code shows the power-off only happens before boot completes. After that it is a warning, and if the vendor app that receives it is disabled (as it is on our debloated unit) nothing appears at all. A Guard panel that shows fan rpm and catches this event is on our roadmap.

What it means for you:

- A replacement fan **must** have a tachometer output on the right pin. Without it the unit powers off at every boot.
- **Never slow the fan with a resistor.** Below 1,000 rpm (as counted) it trips the guard.
- Don't count on the guard to protect you after boot. Listen to your projector.

### The shared switch with the LED

The fan's power comes through GPIO **PB5**, and the same switch powers the LED. One switch, two loads. Consequences:

- The fan cannot run without the LED. You can't let it cool down the box after a movie.
- When the vendor's screen-off screensaver turns the picture off (after 5 minutes idle), it turns the fan off too. The driver pauses the stall guard while the switch is off, so this is safe, but the board then heats up in a closed box with no airflow. We measured CPU 78.1 °C and GPU 75.6 °C after 7.9 h of uptime in that state, at idle load.
- The vendor's Bluetooth speaker mode can also switch the fan off (`persist.sys.fan_off_in_bt`).
- Any extra fan you add needs **its own 5 V or 12 V supply**. Don't hang it on the internal fan connector.

## Noise

| Model | Noise | Source |
|---|---|---|
| HY450 | 47.2 dB | Smart Home Hookup review (2024) |
| HY450C | over 50 dB, constant speed | laurentwillen review (2026) |

The noise never changes, because the speed never changes. 4PDA owners report rattles from the blower mount, fixed with foam damping rings on the blower's locating pins and foam in the case gaps. Nobody measured the improvement in dB. Others use 3D-printed exhaust silencers made for the HY320 (Thingiverse 6667462 and 6898547). Put the projector on a firm surface: a soft surface can vibrate along and can block intake vents.

## Replacing the fan

### Comparison table

All 97 × 94 (or 97) × 33 mm, 12 V. Figures from distributor listings and datasheet extracts (2026-12-02). Verify against the current datasheet before buying.

| Fan | Airflow | Noise | Current | Notes |
|---|---|---|---|---|
| Stock EASTRUI DB10033L12L-P (12L class) | 29.1 CFM rated, realistically ~19-22 (estimate) | 43.2 dBA rated, realistically ~45-50 (estimate) | 0.38 A (label) | sleeve bearing |
| Delta BFB1012L | 19.1 CFM | 45 dBA | 0.32 A | about the same as stock |
| Sunon PMB1297PYB3 | 22.4 CFM | 50 dBA | | |
| Delta BFB1012M | 22.6 CFM | 49 dBA | 0.57 A | about +20 % air over BFB1012L |
| EASTRUI DB10033L12M-P (12M) | 33.9 CFM rated | 49.8 dBA | 0.63 A | same frame, mounts and probably connector as stock |
| Delta BFB1012H | 25.4 CFM | 52 dBA | 0.80 A | over the current we'd trust without checking the switch |
| Sunon PMB1297PYB1 | 30.5 CFM | 55.8 dBA | | |
| Sanyo San Ace B97 9BMB12P2F01 | 36.7 CFM | 56 dBA | 0.9 A | too much current |
| Delta BFB1012VH | 38 CFM | 60 dBA | | very loud |

No fluid-dynamic-bearing or "silent" model exists in this size from Delta, Sunon, Sanyo or Wakefield.

### Conclusion: no quieter-and-stronger drop-in

In this frame size, more air means more rpm and more rpm means more noise: roughly **+5 dB for every +20 to 25 % airflow**. There is no blower that is both quieter and stronger than stock. You can pick one:

- **Same noise, better bearing:** a ball-bearing fan in the stock class (Delta BFB1012L). Whines less as it ages.
- **More air, more noise:** EASTRUI 12M (cleanest swap, if you can find a seller) or Delta BFB1012M. Expect about +4 to +7 dB.

If what you want is a quieter projector, a fan swap is the wrong tool. Quieter cooling comes from:

1. **Less heat.** Turn the LED down with the trimmer ([brightness-and-screen-burn.md](brightness-and-screen-burn.md)). A ~30 % cut removes a large share of the heat the blower has to move.
2. **Less flow resistance.** Clean heatsink fins, free intake and exhaust.
3. **A big, slow extra fan** with its own supply, like the 92 mm top fan below.
4. **A ball bearing** for less whine over the years.

### If you swap anyway

- **12 V, 3-wire, with tachometer.** Pick the tach variant (Delta "-F00", or the FG option).
- **Current:** stock draws 0.38 A through the mainboard switch. Stay at or below about **0.6 A** unless you have checked what the switch can carry. That rules out the H and S grades and the Sanyo.
- **Connector:** probably needs re-pinning. Check the pin order (power, ground, tach) with a multimeter on the old fan, not by wire colour.
- **Mechanics:** outlet direction and screw holes must match the duct.
- **Never** a resistor or a slower fan to make it quieter (stall guard).
- **Test:** run it for at least an hour with a bright image and check that the unit stays on and temperatures look normal.
- **Don't mix up connectors.** One owner swapped the fan and IR-receiver connectors while cleaning and lost IR power-on and USB for good (4PDA #41 to #43). Photograph before you unplug anything.

## Board and SoC temperatures

Our measurements on the HY450 (July 2025 firmware):

| Situation | CPU | GPU | Notes |
|---|---|---|---|
| Idle on the launcher, 2 min after boot | 68-69.5 °C | 67-68.7 °C | 2026-12-01 |
| Idle, another day | about 60 °C | | 2026-12-02 |
| 7 s, all 4 cores loaded | 65.5 °C | | from about 60 °C |
| Screensaver (LED + fan off), 3 min | 66.5 → 73.0 °C | 64.3 → 69.9 °C | CPU capped at 672 MHz, rise flattening |
| Screensaver, after 7.9 h uptime | 78.1 °C | 75.6 °C | load 0.2 to 0.4 |
| Video and live-TV use after a screensaver heat soak | 80-87 °C | | |

Community reports for stock units: **87 to 92 °C** under HDMI or video playback (4PDA #11, #80, #94, #132).

Throttling doesn't start until **105 °C** (critical shutdown at 115 °C), so the board normally runs hot without slowing down. See [hardware.md](hardware.md) for the thermal zones and trip points. The HY450 Max, with its replaceable foam filter, was reported at about 71 °C CPU / 66 °C GPU after 2 h in a 22 °C room (#116).

## Cooling mods, ranked

From safest to most invasive. Pick from the top.

1. **Placement and cleaning.** Leave space around the vents, stand it on a firm surface, and clean the grilles with a bulb blower now and then.
2. **External help, no opening.** A quiet external fan aimed at the intake, and/or an exhaust guide that doesn't restrict airflow.
3. **Rear cover only.** Foam damping on the blower pins (rattle), clean the blower and the heatsink fins.
4. **Stick-on SoC heatsink**, if you can reach the SoC without touching the optics. See [SoC heatsink](#soc-heatsink).
5. **Fan swap**, only with an exact-spec match (12 V, tach, ≤ ~0.6 A, same frame) and a 1-hour stay-on test.

Beyond these, owners cut holes in the case for extra fans. That works (numbers below) but is a one-way trip.

For the LCD and polariser specifically, our own plan is: better airflow over the LCD stack through a filtered intake with a sealed light path, a smaller LED cut (−15 to −20 %), a thermocouple on the edge of the heat glass to log what the airflow actually does, and a spare polariser glass. No one has published a long-term result for this yet.

## What 4PDA owners measured

From the HY450 thread on 4PDA (user reports, not our measurements):

| Mod | Result | Post |
|---|---|---|
| Heatsink glued on the SoC | about −10 °C | #13 |
| 92 mm fan on top, blowing through holes cut in the case | board at or below 50 °C, best result reported | #24, #27 |
| 120 mm exhaust fan at the rear | 92 → 64 °C (measured with AIDA) | #80 |
| Same idea, another owner | only about −5 °C | #81 |
| External 9 cm exhaust fan on an HY450C | about 90 → 80 °C under load | #94 |
| Rear fan sealed with hot melt glue, own 12 V supply | "solved overheating" (no numbers) | #145 |
| Foam damping rings and foam in gaps | rattle gone (no dB numbers) | |

The spread on the rear exhaust fan (−5 to −28 °C) probably depends on how well it is sealed to the case and where the air is pulled from. A fan that just recirculates warm air outside the box does little.

## SoC heatsink

The mainboard (silkscreen HY450_QZ713_V1) has a bare, flat SoC and two bare DRAM chips. No heatsink from the factory, naturally.

- A **14 to 20 mm aluminium heatsink** with thermal tape should fit, if the lid clearance allows. Measure the clearance before you buy.
- The board sits outside the blower's airflow, so a heatsink alone works by natural convection. A small extra fan or extra vents help it.
- The community figure is about **−10 °C** (#13).
- Its main value is keeping the stock clocks under long loads, not enabling overclocking. See [hardware.md](hardware.md) for why we don't overclock.

## External fans

The internal fan can't run alone (shared switch with the LED), so any extra fan needs its own supply:

- A 5 V USB fan from a separate USB charger, or
- a 12 V fan with its own 12 V adapter (as in #145).

Don't power an extra fan from the internal fan connector or the PSU board. The mainboard's fan switch was sized for one 0.38 A blower.

A large, slow 92 or 120 mm fan is the quietest way to add airflow. The best results came from a fan on top blowing down through holes over the board (#24, #27).

## Safety

- The power supply board inside is connected to the mains. Unplug before opening and wait a few minutes.
- The LCD panel, polariser glass and their flex cables are fragile. The panel flex latch breaks easily (a folded piece of plastic film works as a shim, #19, #23).
- More airflow pulls in more dust. Filter the intake.
- Mind the airflow direction. Don't add a fan that fights the internal blower.
- Opening the case voids the warranty.

If you are also changing software while you are at it: make a full eMMC backup first, never switch the A/B slot by hand, never run `fastboot oem lock`, never hand-edit the env partitions, and only flash images built for the board `h716m-tuna_p3`. And never read or write `/sys/class/prj/bl_duty`: it crashes the projector.

## Raw notes and sources

Our raw wiki notes:

- [../docs/hardware.md](../docs/hardware.md): fan label, datasheet, comparison, cooling research, measured thermals.
- [../docs/reverse-engineering.md](../docs/reverse-engineering.md): device-tree fan node, `/sys/class/prj` files, duty test.
- [../docs/vendor-driver-source.md](../docs/vendor-driver-source.md): the reconstructed fan driver, stall guard details.
- [../docs/firmware-deep-dive.md](../docs/firmware-deep-dive.md): fan watchdog, screensaver.
- [../docs/community-4pda.md](../docs/community-4pda.md): cooling reports from 4PDA.
- [../docs/log.md](../docs/log.md): dated entries.

Related guide pages: [brightness-and-screen-burn.md](brightness-and-screen-burn.md), [hardware.md](hardware.md).

External:

- 4PDA, "Magcubic HY450 [Android]" thread, posts #11, #13, #19, #23, #24, #27, #41 to #43, #80, #81, #94, #116, #132, #145: https://4pda.to/forum/index.php?showtopic=1102310
- EASTRUI 97 × 94 × 33 mm series datasheet: http://eastrui.com/productsshow/97_x_94_x_33_mm_series10043.html (read 2026-12-02)
- Delta BFB1012 series, Sunon PMB1297, Sanyo San Ace B97: maker datasheets and distributor listings (2026-12-02).
- HY310 fan wiring (one fan, GPIO-switched with the backlight, tach on PH17): well0nez/allwinner-h713-linux, docs/hardware.md: https://github.com/well0nez/allwinner-h713-linux
- HY320 exhaust silencers: Thingiverse 6667462 and 6898547.
- Noise: Smart Home Hookup (HY450, 2024); laurentwillen (HY450C, 2026).

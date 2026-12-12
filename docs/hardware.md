# Hardware & cooling

## Measured thermals (2026-12-01, July firmware, idle on launcher, ~2 min after boot) [C]
- `cpu_thermal_zone` 68–69.5 °C, `gpu_thermal_zone` ~67–68.7 °C.
- CPU trips: 80 °C (**nothing bound: no throttling**), **105 °C passive = where CPU+GPU throttling actually starts**, 115 °C critical (corrected 2026-12-01, see firmware-deep-dive.md).
- Cooling devices: `thermal-cpufreq-0` (max state 7) and `thermal-devfreq-0` (GPU, max 3). **The fan is not a thermal cooling device.**
- CPU: 4 cores sitting at 1.2 GHz at idle (freqs 672 MHz–1.512 GHz; governors include schedutil, ondemand, performance).
- Raw output: `device-audit/thermal-probe.txt`, `perf-baseline-july.txt`.

## Fan [C]
- Platform device `2009800.fan`, driver **pwm-fan**, DT node `/fan` (compatible `pwm-fan`).
- **No hwmon/pwm1 control is exposed**, so speed can't be set from software as-is.
- Vendor `/vendor/etc/init/init.input.rc`: `insmod pwm-fan.ko` / `pwm_fan.ko`, then writes **pwm1=255 (full speed)** to `/sys/devices/platform/fan0|fan1/hwmon/...`. Those paths **don't exist on the HY450** (a script for a 2-fan model), and it chowns `/sys/devices/platform/fan/speedlevel`, which doesn't exist either.
- So the fan most likely runs at a fixed (full) speed [I].
- Prop `persist.sys.fan_off_in_bt=0` means the fan can be turned off in Bluetooth-speaker mode.
- PWM controllers: `pwmchip0` (8 ch) and `pwmchip16` (3 ch). The `motor_ctr` (focus motor) and `prj343x` (tilt/G-sensor) devices are also present.

## Ideas (to evaluate)
- **Software:** investigate why pwm-fan exposes no hwmon (DT `pwms`/`cooling-levels`; needs root shell access via the Magisk app/module). If fixable, add a temperature → fan curve (quieter at idle, more airflow under load) and wire it as a thermal cooling device.
- **Hardware:** see the research results below.

## Cooling research (2026-12-01) [S]
- **No published HY450 cooling mod with measurements was found.** No Noctua/MagLev swap or heatsink mod is documented for this family.
- **Closest hard data (HY310 board, well0nez/allwinner-h713-linux docs/hardware.md, Sep–Oct 2026):**
  - one fan, 3-wire, **no speed control**, switched on/off by GPIO PB5 together with the panel backlight
  - **tach on PH17 (~4860 RPM). No thermistor. A stalled or slow tach (<1000 rpm for >8 s) powers the device off only before boot-complete; after boot it only logs and sends a uevent whose receiver is disabled (vendor-driver-source.md, 2026-12-02).** An unused pwm1 pin (PH18) exists.
- **HY300: the fan is a blower** on locating pins (4PDA snippets). HY450 fan count and size are **unknown**. A Polish disassembly video, "Projektor Led Magcubic HY450 Budowa wewnętrzna" (youtube Ul33XGpRXnA), would show them.
- **Noise:** HY450 47.2 dB (Smart Home Hookup 2024), HY450C >50 dB, constant speed (laurentwillen 2026). Power draw HY450C ~111 W.
- **Heat effects:**
  - LCD polariser yellow/brown spots are the known ageing failure.
  - Dust on the panel (the light path isn't sealed).
  - Focus drifts until warm (~10 min).
  - A 4PDA HY450C owner: CPU ~90 °C under load, ~80 °C with an external 9 cm exhaust fan.
- **Mods reported:**
  - foam damping rings on blower pins and foam in case gaps (removed rattle; no dB figures)
  - 3D-printed HY320 exhaust silencers (Thingiverse 6667462 / 6898547)
  - firm surface or cloth under the unit
- **Risks:**
  - **The tach cutoff**: any replacement fan must be 3-wire with tach, correct pinout, never slowed by a resistor.
    (Voltage: the HY450 main blower is **12 V**, see "Teardown screenshots"; the earlier "5 V" was an HY310 guess.)
  - mains PSU inside; fragile panel/polariser and flex cables; dust; warranty; airflow direction.
- **Ranked safe mods:**
  1. Spacing, firm surface, clean grilles with a bulb blower.
  2. External quiet fan toward the intake and/or an exhaust guide that doesn't restrict airflow.
  3. Rear cover only: foam damping, clean the blower and fins.
  4. Optional stick-on SoC heatsink if reachable without touching the optics.
  5. Fan swap only with an exact-spec match plus a 1-hour stay-on test.
- **Software implication (CONFIRMED 2026-12-01):** duty changes via `/sys/class/prj/speedlevel` do not change RPM (~2440 at 60–100%). The fan speed is fixed in hardware (see reverse-engineering.md).
- **Driver side (2026-12-02, reconstructed pwm_fan.c):** the HY450 DT sets `ntc_num = 0`, so the prj driver runs no temperature fan curve; fan0 duty is set per mode (75/75/100/100 %) and the only automatic action is the tachometer stall guard. See vendor-driver-source.md.

## LED trimmer location, burn-spot cause, cooling plan (2026-12-02) [S + I]
- **Trimmer hole (4PDA #18 = post 135353105, Axxa 18.02.25, six photos in the post, links in public guide brightness-and-screen-burn.md; HY450, not 450C):** turn the projector
  **upside down**, the long side with the **power socket toward you, socket at your right**. Measure **80 mm (author
  ended at 83 mm) from the left short edge** and **39 mm from the far long edge**; that corner carries a rubber foot.
  The trimmer is ~20 mm deep: a blue multi-turn (3296-type) pot beside an "LED+" marking on the LED driver board.
  The author melted the hole with a soldering iron (no risk of plunging into the board); a drill needs a depth stop at
  the case thickness. Adjust ~20 turns counter-clockwise (no hard stop) toward ~72 W at the wall (#92), ≈ −30 %
  brightness (#70). Photos: https://4pda.to/forum/index.php?showtopic=1102310 (post #18; download into the project was
  blocked, not saved). Unplug while making the hole; adjust with an insulated trimming tool (LED driver + mains PSU
  inside).
- **Why spots form (agent research, sources in log):** the iodine-PVA polariser film on the heat-insulation glass
  between LED and LCD absorbs ~55-60 % of the light and turns it into heat inside the film; it degrades by both heat
  and light (photochemical, blue-weighted). Replacement part = "heat insulation glass with polarizer film" (HY300
  72×35 mm etc., ~$5-15). Dust in the unsealed light path makes separate dark spots.
- **Can better cooling keep full brightness? [I]** Only partly: air cooling lowers the film's rise above air
  temperature (≈ 10-15 K cooler can halve the thermal part), but the light-driven part stays. Plan: improve LCD-stack
  airflow (filtered, sealed light path) **and** keep a smaller cut (≈ −15 to −20 % instead of −30 %), log the glass
  temperature (thermocouple at the glass edge); keep a spare polariser glass. No published long-term fan-mod result.
- **Android board / SoC:** passively cooled, separate from the LED/LCD blower; glued SoC heatsink ≈ −10 °C (#13);
  92 mm top fan through the case ≈ board ≤ 50 °C (#24, #27); rear exhaust fan 5-28 °C (#80, #81). The internal
  fan cannot run alone (shares the PB5 switch with the lamp), so any extra board fan needs its own 5 V/12 V supply.
- **Overclock outlook [C measured, I]:** CPU 1512 MHz at 1.10 V, vdd_cpu max 1.16 V -> maybe ~1.6 GHz (+6 %);
  GPU 700 MHz at fixed 0.96 V, no known headroom. Test only on our own mainline kernel (DT under our control,
  RAM boot), not on stock.
- **What others achieved (research 2026-12-02, `re/newos/125_cpuopp.sh`):**
  - H618 (same A53 cores), DietPi forum 2025-05 (Arrafar/AngryMiner): 1632 MHz @1.10 V and 1704-1752 MHz @1.10-1.20 V
    ran but were "unstable and froze too often"; maintainer notes >1.10 V also needs the regulator limit raised.
    https://dietpi.com/forum/t/orange-pi-zero-3-2w-overclocking-not-working/23367
  - H700 (Anbernic handhelds) and H713 projectors: no overclock reports found (H700 stock 1.5 GHz CPU, G31 MP2
    650 MHz).
  - **H713 mainline (cstenger, patch 0055, HY310):** 1416 MHz @1.10 V **corrupted kernel memory** under tens of
    minutes of GPU + display load at 78 °C (crash 40-90 s, n=3); 1296 and 1200 ran 20-45 min clean. HY310's vendor
    table: top usable 1392 MHz @1.10 V (1416 has no voltage). So the mainline series caps the CPU at **1296 MHz**.
  - **GPU "864 MHz" in the H713 project was a mislabelled 432 MHz** (PLL_GPU /2 not modelled, fixed 0268-0270);
    there is no real G31 overclock result on this chip.
- **Consequence for our own OS [C our DTB]:** the HY450 6.18 DTB currently tops out at **CPU 1296 MHz @1.06 V** and
  **GPU 600 MHz** (HY310 bin), while our stock HY450 runs **CPU 1512 @1.10 V (1416 @1.06 V) and GPU 700 MHz** (bin
  0x000a0040). First job = restore our unit's stock points (1416/1512, GPU 700) with HY450-specific OPPs and validate
  them with the project's 45-min GPU+display soak (`tools/video/soak-display-only.sh`), not a short CPU load.
  Beyond 1512 MHz the H618 data says it is unlikely to pay off; a heatsink mainly helps sustain stock clocks.

## Teardown screenshots (user, disassembly video, 2026-12-02) [S photos]
- **Main blower label:** "BRUSHLESS DC FAN **DB10033L12L-P**, **DC12V 0.38A**", maker "Dongguan … Intelligent Industrial
  Co., Ltd" (no datasheet online). "10033" = the standard **97 × 94 × 33 mm blower** class (AVC BA10033, Delta BFB1012,
  "9733"); "L" = low-speed variant (~4.6 W). It blows across the LED heatsink fins. **Correction:** the older note
  "replacement must be 5 V" (HY310 inference) is wrong for this fan: it is **12 V, 3-wire** (tach checked by the
  mainboard stall guard, >= 1000 rpm, measured ~2440 rpm stock).
- **Upgrade candidates, same size [S Delta datasheet extracts via datasheets.com, verify before buying]:** Delta
  BFB1012L 0.32 A / 19 CFM / 45 dBA (≈ stock), **BFB1012M 0.57 A / 22.6 CFM / 49 dBA (+~20 % air)**, BFB1012H 0.80 A /
  25.4 CFM / 52 dBA (+~33 %). Pick the tach ("-F00"/FG) variant; ball bearing outlasts sleeve. Constraints: the fan is
  switched by the mainboard (PB5) — stock draws 0.38 A, so stay ≤ ~0.6 A unless the switch is checked; connector
  probably needs re-pinning; outlet direction and screw holes must match the duct.
- **Maker identified via the HY320 fan (user photo 2026-12-02):** **EASTRUI** = Dongrui Intelligent Industrial Co.,
  Ltd. (www.eastrui.com, site not reachable from here). HY320 blower: **DB7530L12M-F, 12 V 0.30 A**, 75×75×30 mm,
  3 wires (red/black/yellow = tach). Part-number pattern [I]: DB<size> L 12 <speed L/M> -<option>; "-F" likely tach
  output. HY450 = DB10033 L 12 **L** -P (low speed). So the cleanest upgrade is the same maker's **DB10033L12M-P**
  (medium speed) if a seller has it: identical frame, mounting and connector. The HY320 fan itself is smaller and
  weaker -> not an HY450 upgrade.
- **EASTRUI 97×94×33 mm series datasheet** (http://eastrui.com/productsshow/97_x_94_x_33_mm_series10043.html, read
  2026-12-02; catalog name DB9733*12x, sleeve bearing, PPS frame/impeller, 4-pole BLDC):
  12L 3000 rpm 0.40 A 4.8 W 29.1 CFM 23.6 mmAq 43.2 dBA (= our stock fan class, label 0.38 A) |
  **12M 3500 rpm 0.63 A 7.6 W 33.9 CFM 32.1 mmAq 49.8 dBA** | 12H 4000 rpm 1.10 A 54.9 dBA | 12S 4500 rpm 1.50 A 57.7 dBA.
  12M = +17 % airflow, +36 % static pressure (what pushes air through the heatsink fins), +6.6 dB, 0.63 A. Above
  12M the current (1.1-1.5 A) is too much for the mainboard fan switch without checking it. Cross-brand CFM figures
  are not comparable (Delta rates the same size lower).
  Their "97×94×33 mm (A Series)" (DE9733*115/230 L/M/H/S, ball bearing, PBT) is a **mains-voltage (115/230 V) EC
  blower** -> not usable on the projector's 12 V fan connector (its CFM figures equal Delta BFB1012's).
- **Quieter-and-stronger search (2026-12-02, distributor listings/datasheet extracts) [S]:** 97×94(97)×33 mm, 12 V:
  Delta BFB1012L 19.1 CFM 45 dBA 0.32 A | Sunon PMB1297PYB3 22.4 CFM 50 dBA | Delta BFB1012M 22.6 CFM 49 dBA 0.57 A |
  Sunon PMB1297PYB1 30.5 CFM 55.8 dBA | Sanyo San Ace B97 9BMB12P2F01 36.7 CFM 56 dBA 0.9 A | Delta BFB1012VH 38 CFM
  60 dBA. No FDB/"silent" model in this size. EASTRUI's 12L claim (29 CFM at 43 dBA) beats every reputable maker by
  ~10 dB -> optimistic rating; the stock fan is realistically in the ~19-22 CFM / 45-50 dBA class [I].
  Conclusion: in this size, more air = more rpm = more noise (~+5 dB per +20-25 % air); no quieter-and-stronger drop-in.
  Quieter cooling instead: lower heat (trimmer), lower flow resistance (clean fins, free intake/exhaust), a large
  slow external/top fan with its own 12 V supply (4PDA 92 mm top fan), ball bearing for less whine over time.
- **Mainboard:** silkscreen **HY450_QZ713_V1**, SoC marked **H716** (sold as H713/H716M, our sun50iw12p1), two Samsung
  (SEC) DRAM chips (2 GiB), AIC8800 Wi-Fi module, connectors incl. FAN and MOTO. SoC and DRAM are bare and flat ->
  a ~14-20 mm aluminium heatsink with thermal tape fits if the lid clearance allows (measure); the board is outside
  the blower's airflow, so a small extra fan or vents help the heatsink.
- **PSU/LED driver board:** a blue multi-turn trimmer is visible next to the transformer, consistent with the 4PDA
  trimmer location (LED driver on the PSU board).

## Measured 2026-12-02 (device-audit/v3-measure.txt, July build, v1.2 module) [C]
- **Wi-Fi/BT chip = AIC8800D80:** SDIO c8a1:0082 (func 1) + c8a1:0182 (func 2); the driver logs "matched chip: aic8800d80". So the April-2026 D80 firmware set from the H726 builds applies (re/newdrivers/REPORT.md). MACs from `addr_mgt` (SID path) recorded in the measurement file.
- **CPU (vdd_cpu regulator, range 0.81–1.16 V):** available steps are 672/792/1008/1104/1200/1320/1416/1512 MHz. **1512 MHz runs at 1.10 V** (measured under a 4-core load), 1416 at 1.06, 1320 at 1.00, 1200 at 0.96. 1296 and 1392 have 0 µV in the OPP table and are **not offered** by cpufreq. So the cstenger "0 µV at 1512" problem does **not** apply to this unit, and a 1392 MHz cap is impossible. Governor schedutil; idle at 1104–1200 MHz.
- **Thermal:** CPU zone policy is **power_allocator**: trip0 80 °C = start of control, trip1 105 °C = control target, 115 °C critical. GPU zone step_wise without trips. Idle about 60 °C; a 7 s 4-core load reached 65.5 °C.
- **GPU:** Mali-G31 "1 cores" (core mask 0x1), stock r20p0 UK 11.17. Bin `opp_table_name 0x000a0040` → usable OPPs 174/232/348/**700 MHz** at 0.96 V (150/200/300/600 rejected for this bin). **Runs fixed at 700 MHz** (pll-gpu reads 696 MHz), dvfs off, power_policy coarse_demand.
- **VE:** pll-ve / ve-core 432 MHz.
- **SoC:** sun50iw12, chiptype 0x40, batch 0x18600001, secure "normal".
- **Lamp setting** writes `/sys/class/backlight/tv` = the **ge2d** driver's backlight (brightness 100/100). That's the PWM path mainline found not wired to the LED. **Tested 2026-12-02: 100 → 50 gave no visible dimming (watched by the user); restored to 100. The trimmer is the only way to lower LED current.**
- **Screen-off screensaver is active:** `persist.screenoff.enable=1`, screensaver = com.htc.screensaver, idle timeout 5 min.
- **Keystone persists in vendor props:** after a cold boot `persist.sys.keystone.{lt,rt,lb,rb}` (and `persist.hisi.keystone.*`) hold corner pixels (lt 29,1051 / rt 1891,1051 / lb 0,0 / rb 1920,0), while `persist.display.keystone_*` and `persist.htc.keystone.*` are all 0. Auto keystone and auto focus (tpryauto/tpryxcrt) are off.
- **Physical-memory device holders at idle:** tvserver (root) holds cpu_comm and mcu_comm; composer holds ge2d and mali0; SF, MagcubicOS and toofifi hold mali0. Nobody holds hidtvreg, demux, sunxi_memremap or cedar at idle. Root holders aren't affected by `lock_nodes`. Recheck during video/HDMI-in. /dev/bufmem does not exist.
- **Memory:** 2 GB, about 1.3 GB available right after boot.
- **IoC check:** clean. Only Magisk, Guard and our WebView overlay are third-party (installer null). Three hosts not yet blocked (fixed in v1.3). `persist.appupdate.enable=1` is a leftover StoreOS flag (StoreOS is uninstalled); v1.3 now resets it.
- **Screensaver thermal run (2026-12-02, device-audit/ss-monitor-20261202.txt):** screensaver (lamp + fan off) with the 672 MHz cap. CPU 66.5 → 73.0 °C and GPU zone 64.3 → 69.9 °C in 3 min; the rise slows (about +4 °C in the 2nd minute, +1 °C in the 3rd); CPU load 1.1 → 0.2, GPU suspended almost all the time. The cap held for the whole run (cur = max = 672 MHz). Heat now comes from the board itself (passive cooling only), not CPU work.
- **Extra SoC cooler: free PWM pins and fan connections (research 2026-12-12, stock DT dt_h713may.dts + our DT) [C DT / I routing]:**
  PWM-capable pins in stock's pin table: PH17 (pwm0), PH18 (pwm1), PB4 (pwm2), PB5 (pwm3), PA12 (pwm4); s_pwm on the
  R-domain too. Used: **PB5** = lamp + main blower switch (panel_bl_en, fan-power); **PH17** = main blower tach (stock
  pwm-fan names PWM0 but the 3-wire blower has no PWM input). **PB4** = panel_pwm_ch 2, 25 kHz backlight PWM that dims
  nothing (lamp not dimmable) -> most likely routed to the LED/PSU connector and unused: the best candidate for a
  cooler's PWM line. **PH18 and PA12** appear only in the pin table, no device uses them -> unknown whether routed at
  all (maybe test pads). No second fan header: stock's fan1 node has no GPIOs (two-fan models); FAN = 12 V blower,
  MOTO = focus motor (PH4-PH7, limiter PH14). Power for a 5 V cooler (e.g. Raspberry Pi 5 Active Cooler): the USB-A
  port's 5 V (usb1-vbus, GPIO-switched regulator, software can turn it off). Finding where PB4/PH18/PA12 surface
  needs a toggle test (drive the pin as a slow square wave from Linux, user probes connector pins/pads).

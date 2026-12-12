# Reverse-engineering findings (2026-12-01, July build 20250731)

Sources: the July factory image (DT decompiled with dtc), the July `vmlinux` with symbols, and live root probes. **ADB root:** Magisk → Superuser → + → tick **Shell**; done 2026-12-01; revoke the same way. Raw outputs are in `device-audit/*.txt`; DTS in WSL `~/ota-work/dt/sunxi.dts`.

## Fan [C]
- **DT `/fan` (vendor pwm-fan driver, built into the kernel):**
  - pwm0, period 40 µs (25 kHz), default duty 50
  - `fan0` curve: temps 30/40/50/55/60 °C → duty 70/80/90/95/100; `fan_policy=1` → `duty-array-policy1` 75/75/100/100
  - `fan-power-gpio` PB5, tach `fg-gpio` PH17, `fg-warn-speed` 1000 RPM × 8
  - `ntc_num=0` (no thermistor); `temp_warn` 55, `temp_poweroff` 60
- **Live control:** `/sys/class/prj/` (all **0777**).
  - `speedlevel` (duty), `fanpolicy`, `fanid`, `fan2power`, `info` (`fan0_duty=75 fan0_rpm=2415`)
  - `ledtemp`, `lcdtemp`, `avdtemp` = 99 (no sensor)
  - `lcdadc` 1800, `mode`, `blid`, `dcstate`, `batlevel`
- **⚠ Reading OR writing `/sys/class/prj/bl_duty` crashes/reboots the device.** It is a NULL dereference: bl_nums=0 and `panic_on_oops=1`. `CameraGpio` returns an I/O error. Never touch either. `blid`/`fanid` show counts, not the selected index. See [firmware-deep-dive.md](firmware-deep-dive.md).
- **Test:** duty 100/60/75 → **RPM stays ~2430–2460**. The PWM line isn't wired to the fan; it runs at a fixed speed. **Software fan control is impossible**, so cooling changes are hardware-only.

## CPU [C]
- Governor **schedutil**, 672 MHz–1.512 GHz (OPP table in DT).
- At idle, **48% of the time was spent at 1.512 GHz** because of the accelerometer IRQ storm (below).

## Accelerometer IRQ storm: FIXED at runtime [C]
- Chip **STK8BA53** (`stk83xx` driver, i2c 1-0018, `/sys/class/input/input3/stk83xx/`). The IRQ `stk_acc_irq` is a **level-triggered** sunxi pio line.
- **Vendor regs:** 0x10=0x09 (~31 Hz), 0x17=0x10 (data-ready IRQ on), **0x20=0x01 (INT1 active-high)**, 0x21=0 (not latched). The idle low pin vs the level trigger gives **~759 IRQ/s**, `kworker stk_acc_int` ~12% CPU, `sugov` ~10%, and CPU busy ~13% at idle.
- Driver register write: `echo "<reg> <val>" > .../stk83xx/send` (both hex).
- **Fix: `echo "20 0" > send` (INT1 active-low), keeping 0x17=0x10.** Result: **31 IRQ/s (one per sample), busy 13% → 9%, keystone tilt `prj343x/xyz_data` still live.**
  - Turning data-ready off as well (`17 0`) gives 0 IRQ/s and 4% busy, **but freezes `xyz_data`** (breaks auto keystone). Don't.
- **Not persistent:** needs module `service.sh` (and possibly re-applying after suspend/resume; to verify).
- Android's only accelerometer client was **WindowOrientationListener** (auto-rotate). Set `settings put system accelerometer_rotation 0` (done; harmless on a projector).

## Network listeners (root `netstat -tulnp`) [C]
- `com.mphotool.airplay`: TCP 7000/7002/7102/9528/55556, UDP 5353/42366
- `com.android.toofifi`: TCP 7889/7890/8890/10008/10012/10013 plus 12 UDP (6777–6999, 10014/10016)
- `com.huawei.connection` (Cast+ engine inside the casting suite): TCP 62110, UDP 5684 (CoAP)
- `com.mphotool.dlna`: UDP 1900 plus ephemeral
- `com.mphotool.usbcastserver`: 127.0.0.1:27015
- **`android.hardware.audio.service`: TCP 0.0.0.0:14035** = **AOSP stub sound_trigger HAL** (`/vendor/lib/hw/sound_trigger.primary.ares.so`) network control console (`>>>`; commands to fake wake-word events). **A client disconnect crashed/restarted the audio service.** Unauthenticated, LAN-reachable. Fix: firewall it (iptables in the module) or drop the stub library.
- adbd 5555.

## DRM [C]
- OP-TEE present (`/dev/tee0`, `tee_supplicant`, keymaster 4.1 / gatekeeper "aw"), Widevine HAL 1.3 (lazy), **no liboemcrypto** → **Widevine L3** confirmed. PlayReady and ClearKey plugins also present.

## Keystone / projection [C]
- **Corners:** `persist.sys.keystone.{lt,rt,lb,rb}` as "x,y" (current lt 29,1051 / rt 1891,1051 / lb 0,0 / rb 1920,0) plus `persist.sys.keystone.update`. Mirrored in `persist.hisi.keystone.*`. The `persist.display.keystone_*` and `persist.htc.keystone.*` variants are all 0.
- **Tuning:** `persist.sys.keystone_offset` -0.4, `keystoneAngle` 2, `keystone_new` 1, `keystoneAdjust.enable` 1, `focus_delay` 2000, `focusupdn` 1.
- **UI:** `persist.sys.manualkeystone_*` = `com.htc.magcubicos/.activity.CorrectionActivity`; init angle = `com.htc.magcubicos.activity.InitAngleActivity`.
- **HALs present:** `vendor.display.config@1.0::IDisplayConfig/default` (34 methods, **no keystone**: "transaction 36" does not exist on our build; keystone = SurfaceFlinger transact 1050, see firmware-deep-dive.md), `vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer`.
- Tilt: `/sys/devices/platform/prj343x/{xyz_data,sensor_angle,sensor_offset,sensor_type,sensor_report}` (0777).
- **Focus motor:** DT `motor_ctr`, 4-phase stepper PH4–PH7, end-stop PH14, 8-step table.

## Vendor apps (offline RE 2026-12-01, `re/vendor-apps/`, sources in `src/`)
- **Manual keystone [C]:** CorrectionActivity → SF 1050. Floats = per-corner inset ‰ × 0.001, order LBx,LBy,LTx,LTy,RTx,RTy,RBx,RBy. Step 1‰ → 8‰ on repeat. Limit: inset + opposite ≤ manualKeystoneWidth/Height (1000). Writes `persist.htc.keystone.*` (UI echo only). **SurfaceFlinger itself persists every 1050 call** into `persist.display.keystone_*` (8 property_set calls at libsurfaceflinger 0xc6578..; per-mille [I]) and re-reads them at boot, so manual keystone survives reboot [C, 2026-12-02, scripts in re/guard2/; verify on device]. Auto keystone (when `persist.sys.tpryauto`=1) uses `persist.sys.zoom.value` as the manual base.
- **Auto keystone [C]:** PWM `start_new_keystone`.
  - Gate: `persist.sys.tpryauto` (0 now).
  - Pitch = atan(y/√(x²+z²)) − zero + `keystone_offset`, clamped ±45°.
  - Pinhole model with half-FOV DU_LR_V/DU_HP_V at distance 1500, plus HOSTPER lens offset. Base quad = `persist.sys.zoom.value`. Pitch only.
- **Init angle [C]:** writes "1" to `prj343x/sensor_offset`. Zero kept in `/oem/sensor_calib` or `/oem/gsensor_data`; the backup has none, so the device was never calibrated.
- **Focus [C]:** no AF on HY450 (vafocus needs a camera). motor_ctrl = `(cmd<<8)|0x80|steps`.
  - cmd 1/2 (`386`/`642`, factory app and closedialog) and cmd 8/9 (`2178`/`2434`, PWM focus keys 288/289) take the same queue and PH14 end-stop path. Correction 2026-12-02 (reconstructed motor-control.c): the only difference is the `autofocus` flag, i.e. busy-wait (1/2) vs sleeping (8/9) step delays. The end-stop bypass is `motor_ctrl_no_limit` / `motor_ctrl_time` (one step, no end-stop check).
  - Safe API: 386/642 every ≥24 ms with an end-flag check.
- **Power key [C]:** PWM starts `persist.sys.power_class` (closedialog WeiMiMainActivity). With closedialog disabled, a short press does nothing (ActivityNotFoundException is swallowed, see ota/logcat-ota.txt). Holding about 3 s powers off.
  - Also lost: fan-error/over-temp overlays and the `com.htc.manualfocus` dialog.
  - Fix in Guard: point power_package/class at a Guard activity.
- **Screen-off screensaver [C, July framework, 2026-12-02]:** when a dream starts and `persist.screenoff.enable=1`, PowerManagerService calls `PrjScreen.set_led_power(3, 0)` = `fan2power=0` (lamp + fan off, `htc.screensave.running=1`). Any key: PhoneWindowManager wakes the dream and 800 ms later `set_led_power(3, 1)`. ShutdownThread also calls `set_led_power(3, 0)`. The fan driver pauses its tach watchdog while the line is off (flag data+500), so this is safe. `persist.dozing.enable=1` instead sets fan mode 4. Guard 2.0's power menu reuses this path ("Lamp off").
- **/Reserve0/prj_mode** is written by `PrjScreen.set_brightness_level` (brightness/fan "device mode"), not projection orientation [C]. This conflicts with display/REPORT.md. Projection orientation is the firmware mirror word + UI CTRL bit, see [projection.md](projection.md).
- **Factory keys [C]:** 300 = HYK_TEST menu; 299 = FACTORY_RESET when that menu is on top. Developer mode = About → Device model ×5.
- **HDMI [C]:** no auto-switch exists. Hotplug = `android.intent.action.TIF_HOTPLUG_CHANGE` (device_id, state). Boot source = `persist.sys.default_source`.

## Other [C]
- `persist.sys.power_package=com.htc.closedialog`, `power_class=com.htc.closedialog.WeiMiMainActivity` (power-button dialog owner). **Closedialog is disabled since day 1.** The short press is dead; see Vendor apps above.
- IR receiver `s_cir` on PL9. Input devices: sunxi-gpadc1, sunxi-keyboard, sunxi-ir-uinput, HYSD-VATOUCH368, stk83xx.
- **MagcubicOS app tiles [C, 2026-12-02]:** the YouTube tile runs `startNewApp("com.google.android.youtube.tv")`, falling back to `com.google.android.youtube`. If neither is installed, it calls `requestChannelData()`, which asks the vendor app store (`http://store-api.aodintech.com/app/list`, `/app/install/report`, `/app/update/check`; blocked in our hosts) for an install. That failure is the "abnormal data acquisition" toast. With YouTube installed from Play, the tile launches it directly. Netflix and Fili TV tiles work the same way.

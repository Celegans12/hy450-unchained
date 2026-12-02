# Input, sensor and misc drivers (offline RE, July build, 2026-12-01)

[C] = confirmed, [I] = inferred. Raw files are 01_* to 23_* in this folder.

## Loadable modules
Only explicit insmod lines in rc files load modules. modules.load is ignored [C].

| Module | What it is | Hardware present? | Loaded? | Verdict |
|---|---|---|---|---|
| xvatouch | Virtual touchscreen "HYSD-VATOUCH368" (input5), fed by tpjz `libXcTouch.so` (camera-based projected touch) | virtual; needs a specific USB camera [I] | yes, via init.camera.rc (also `chmod 777 /dev/video*`) | dead weight; root could inject touches [I] |
| gslX680new | Touchscreen | no | no | dead |
| init-input | Helper library | n/a | no | dependency only |
| stk3x1x | Proximity sensor: auto-off via KEY_POWER | no | no | dead |
| hall_sensor | Lens/lid hall switch | no | no | dead |
| gspca_main | Webcam core (no subdrivers; UVC is built in) | n/a | no | useless |
| logger | Legacy log driver | n/a | no | obsolete |
| incrementalfs | Incremental installs | n/a | no | harmless |

- **Accelerometers:** lsm6dsr, lsm6dsv and kxtj3 are alternative parts in the DT. Only stk83xx probes [C].
- **input1:** missing from the captured input list. Probably the IR device s_cir_rx [I].

## Built-in vendor drivers
| Driver | Nodes and modes | Notes |
|---|---|---|
| sunxi-sysinfo | `/sys/class/sunxi_info/sys_info` 0644: serial/chip ID, secure state, rotpk. `key_info` 0644 reads efuse keys. `/dev/sunxi_soc_info` 0660 system:mediadrm | stable device ID |
| sunxi-smc | **`/dev/sunxi_smc` 0666**. ioctl 0x5601 → SMC 0x8000ff05 secure readl at any address, up to 10 words | SELinux: mediaserver only [C]; ATF filtering decides what it can reach [I] |
| sunxi_standby | `time_to_wakeup_ms` 0644, `dram_crc_paras` 0644 | root only |
| sunxi-dump / dump_reg | "sunxi-reg" dump/write/compare 0644 | root register poke |
| sunxi-sid / nvmem | chip ID, OPP bin, thermal calibration | |
| sunxi-bootevent | `/proc/bootevent` 0666, max 255 B | harmless |
| sunxi-ir-dev + rc keymaps | s_cir_rx, `/proc/sunxi_ir_protocol`, rc0 protocols/filter/wakeup 0644 | wake source |
| sunxi-keyboard (LRADC) | **`/sys/class/lradc/keyboard_verify` 0777** | factory flag [I] |
| sunxi_gpadc | `/sys/class/gpadc/*` 0644 | |
| sunxi_nsi | bus QoS 0644; bandwidth/latency counters 0444 | useful for measuring DRAM bandwidth |
| rtc-sunxi | `flag` 0664, `/dev/rtc0` 0640 | power-off alarm |
| platform core | watchdog, hwspinlock, rpmsg/amp, pinctrl, clk, pwm, sunxi_pwm_regulator (vdd-cpu) | no AXP PMIC; the CPU rail is PWM-regulated [C] |
| usb / gmac debug | udc_reg, ehci_reg, ed_test 0644; mii_write 0664 | root only |
| sunxi_drm_heap | `/dev/sunxi_drm_heap` 0777 | not reviewed |

- **Not built:** the CE/SS crypto driver, DRAM devfreq, scenelock, dramfreq, sunxi_trace [C].
- **Also world-writable:** `/dev/i2c-2` 0777 and `/dev/video*` 0777 [C].

## IR remote
- **Receiver:** s_cir (PL9) does raw capture. rc-core decodes NEC, RC5 and RC6 into "sunxi-ir" / s_cir_rx [C].
- **multi_ir daemon:**
  - Reads `/proc/sunxi_ir_protocol` (default NEC).
  - Loads `customer_ir_<addr>.kl` from /vendor/usr/keylayout and /oem/keylayout.
  - Injects key events through uinput `sunxi-ir-uinput`, which maps them to Android keycodes including PRJ_*.
  - Has a virtual-mouse mode [C].
- **.kl format:** decimal NEC command, e.g. fd02 `key 29 POWER` (0x1d) [C].
- **Remotes on the device:** /oem/keylayout has 1608, 3412, fd02 and ff00. Ours is probably fd02 or ff00 [I].
- **Wake codes:** DT cir_param/standby_param hold 19 address:power pairs, e.g. ff00:0x14, ff00:0x45, fd02:0x1d, 2992:0xf2. The power key is PL4 [C]. They are consumed by ATF/SCP [I].
- **⚠ Factory remote:** `customer_ir_3412.kl` maps PRJ_FACTORY_RESET, PRJ_CLR_DATA and test modes. Any IR blaster sending NEC address 0x3412 can send them [C]. Whether they ask for confirmation is untested.
- **Second remote:** add a `customer_ir_<addr>.kl` (low risk). Power-on from standby would also need a dtbo `cir_param` change [I].

## Power
- **Suspend [C config / I flow]:**
  - SUSPEND is enabled and goes through PSCI to ATF/SCP.
  - Wake sources: IR, RTC, LRADC/power key, USB, gmac.
  - standby_param: power_down=0; status LEDs on PL0/PL1.
- **"Off":** with closedialog disabled and screenoff.enable=1, a short power-key press is probably screen-off or suspend [I]. To check: `/sys/power/wakeup_count` and `suspend_stats`.
- **DRAM:** fixed clock set by boot0, no devfreq. NSI runs at 400 MHz [C].
- **cpuidle:** PSCI with the menu governor; cpu-sleep (59 µs exit) and cluster-sleep (74 µs exit) [C].

## Crypto and RNG
- **Crypto:** the CE is enabled in the DT but has no driver. AES and SHA2 use the ARMv8 CE instructions. Crypto self-tests are off [C].
- **hwrng:** OPTEE only [I]. RANDOM_TRUST_BOOTLOADER is off.
- **tee/optee:** built in, so their rc insmods fail harmlessly [I].

## Opportunities
1. **service.sh permissions:**
   - `chmod 0600 /dev/sunxi_smc`, then test DRM playback.
   - 0660 for /dev/input/*, /dev/video*, /dev/i2c-2, /proc/bootevent and keyboard_verify.
2. **Remove `customer_ir_3412.kl`** (the factory remote).
3. **Stop loading xvatouch.**
4. **Our own remote .kl**; wake-on-IR through a dtbo.
5. **CPU tuning:** cap the CPU or tune schedutil.
6. **sys_info:** 0640 if apps can read it.

## Do not touch
- **Register and debug writes:** sunxi-reg write, dram_crc_paras, time_to_wakeup_ms, NSI QoS, USB/gmac debug writes, sunxi_smc on secure addresses, key_info, RTC flag, /dev/i2c-1.
- **IR configuration:** rc wakeup_protocols/filter; cir_param and standby_param (except via a tested dtbo with FEL ready).
- **Keys:** the PRJ_FACTORY_* and PRJ_CLR_DATA keys.

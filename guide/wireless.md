# Wi-Fi and Bluetooth

The HY450 uses an AIC8800D80 combo chip: Wi-Fi 6 (single stream) over SDIO and Bluetooth over a UART. It works better than its price suggests. The link speed is limited mostly by your router's channel width and by the SDIO bus, not by the driver, and power saving costs nothing measurable. This page covers how the chip is detected, which drivers and firmware load, what we measured, the security-relevant parts of the driver, and what we decided not to change.

Everything here was found on our unit with the vendor's July 2025 firmware, in offline analysis of that firmware (December 2026) and in live measurements (2026-12-02).

## Contents

- [At a glance](#at-a-glance)
- [Which chip is it?](#which-chip-is-it)
- [How the firmware picks a driver](#how-the-firmware-picks-a-driver)
- [Drivers and firmware versions](#drivers-and-firmware-versions)
- [Measured performance](#measured-performance)
- [Driver settings and other knobs](#driver-settings-and-other-knobs)
- [MAC addresses](#mac-addresses)
- [Bluetooth](#bluetooth)
- [Security notes](#security-notes)
- [Newer firmware: why we didn't install it](#newer-firmware-why-we-didnt-install-it)
- [Mainline Linux](#mainline-linux)
- [Practical tips](#practical-tips)
- [Raw notes and sources](#raw-notes-and-sources)

## At a glance

| Item | Value |
|---|---|
| Chip | **AIC8800D80** (AICSemi), confirmed on the device |
| Wi-Fi bus | SDIO, host `sdc1` (bus 1), 4-bit, 50 MHz, 3.3 V signalling |
| SDIO IDs | c8a1:0082 (function 1) and c8a1:0182 (function 2) |
| Wi-Fi standard | Wi-Fi 6 (802.11ax), 1 × 1, 2.4 and 5 GHz, 20/40/80 MHz |
| Bluetooth bus | UART `/dev/ttyS1` at 1.5 Mbaud |
| Wi-Fi driver | `aic8800_fdrv` 20250225-004-6.4.3.0 (RivieraWaves base) |
| Measured link | 286 Mbit/s (HE, 1 stream, MCS 11, 40 MHz) at −40 dBm |
| Practical ceiling | about 200 Mbit/s raw, set by the SDIO bus |
| Remote | Bluetooth LE |

## Which chip is it?

The firmware supports a whole zoo of Wi-Fi chips, because the same software runs on many boards. For a long time we only knew "some AIC8800". On 2026-12-02 we read it from the device:

- SDIO IDs **c8a1:0082** and **c8a1:0182**.
- The driver log says `matched chip: aic8800d80`.

So it is the **AIC8800D80**. On the mainboard it is a separate module labelled AIC8800 (see [hardware.md](hardware.md)).

The chip and the mainline Linux project for H713 projectors agree on the wiring: Wi-Fi power and enable on pins PM0 and PM1, the same as on the HY310.

## How the firmware picks a driver

The vendor didn't hard-code the Wi-Fi chip. Instead a detection tool decides at every boot:

1. `wl_info` (`/vendor/bin/hw/wireless_hwinfo`, runs as root with network-admin rights) powers the Wi-Fi slot through `sunxi-wlan/rf-ctrl`.
2. It reads the SDIO or USB ID of whatever answers.
3. It looks the ID up in a built-in table plus `/vendor/etc/hwinfo.conf`. The AIC rows are:

   | ID | Name | Driver |
   |---|---|---|
   | 5449:0145 | aic8800 | aic8800_fdrv |
   | c8a1:c08d | aic8800 | aic8800_fdrv |
   | c8a1:0182 | aic8800d80 | aic8800_fdrv |

4. It writes the result into properties (`persist.log.tag.wlan_vendor`, `bluetooth_vendor`, `module_info`, `bluetooth_support`).
5. Because `bluetooth_vendor=aic`, init loads `aic8800_bsp` and `aic8800_btlpm` (with `assert_level=3`). The init script also names an `aic8800_btusb.ko` that doesn't exist. Nobody noticed.
6. The Wi-Fi HAL then loads `/vendor/lib/modules/aic8800_fdrv.ko`.

The vendor's `modules.load` list is not used. The other wireless drivers in the firmware (Realtek 8188fu, 8723du, 88x2bs, 88x2cu and their Bluetooth drivers, ATBM602x, Unisoc/Spreadtrum, XRadio XR819, and a few more) only load if detection picks that vendor. Our inference is that a supported USB Wi-Fi dongle plugged in at boot could be picked up this way. We have not tried it.

## Drivers and firmware versions

| Component | Version | Notes |
|---|---|---|
| `aic8800_fdrv` (Wi-Fi) | 20250225-004-6.4.3.0 | RivieraWaves "rwnx" base |
| `aic8800_bsp` (platform glue) | aic-bsp-compatible(sdio)-20250225-001 | |
| `aic8800_btlpm` (BT low power) | aic-btlpm-20220429-010 (1.3.3) | |
| `sunxi_addr` (MAC addresses) | v1.0.11 | loaded early from vendor_boot |
| BT patch, 8800D80 | u02, git 6db5c01, 2024-12-24 | the one our chip uses |
| BT patch, 8800DC | u02, git a537393, 2024-11-26 | for another chip variant |
| Wi-Fi firmware (`fmacfw`) | no version string | unchanged by the vendor OTA |

All modules were built in the Hotack "H713_SDK_V1.3" tree. Tx power tables live in `aic_userconfig_8800d80.txt` (2.4 and 5 GHz) and `aic_userconfig_8800dc.txt` (2.4 GHz only). Files called `wifi_board_config.ini` and `wifi_2355b001_1ant.ini` belong to other chips and are not used.

## Measured performance

Measured 2026-12-02 on our home network:

| What | Result |
|---|---|
| Band and channel | 5 GHz, 5,260 MHz (channel 52) |
| Signal | −40 dBm |
| Link rate | **286 Mbit/s** both ways |
| What that rate means | HE (Wi-Fi 6), 1 stream, MCS 11, **40 MHz** channel |
| Maximum the driver reports | 600 Mbit/s (80 MHz) |
| SDIO bus | 4-bit, 50 MHz, 3.3 V → about 25 MB/s ≈ 200 Mbit/s raw |

**The link rate.** Our router used a 40 MHz channel. The projector supports 80 MHz (`use_80=Y`). Switching the router to 80 MHz is the only easy link-rate gain, but see the next point.

**The real ceiling is the bus.** The SDIO bus runs at 50 MHz with 4 data lines and 3.3 V signalling. The AIC platform driver disables the faster UHS DDR50 mode, and true UHS needs 1.8 V I/O, which this board doesn't use. That caps raw throughput at about 200 Mbit/s, below even the 40 MHz link rate. Forcing a faster bus mode is possible in theory but would risk losing Wi-Fi, which on a box without Ethernet also means losing ADB. Not worth it: 4K streaming needs about 25 Mbit/s.

**Power saving.** The driver has power saving on by default. We measured whether it hurts latency, pinging the router 40 times:

| Ping interval | Power save on (default) | Low-latency mode forced on |
|---|---|---|
| 4 per second | 3.9 ms average | 4.9 ms average |
| 1 per second | 5.0 ms average | 5.3 ms average |

Both showed similar 20 to 34 ms spikes. Power saving doesn't hurt here, so we left it on.

**A note on "Wi-Fi 5 vs Wi-Fi 6".** A user on the XDA H713 thread claims the chip is really Wi-Fi 5. On our unit the link is negotiated as HE (802.11ax) at MCS 11, which only Wi-Fi 6 has. Our measurement wins. That said, with one stream and a 200 Mbit/s bus, the label matters less than it sounds.

**Big files.** A 4PDA owner complained about slow Wi-Fi copying 15 GB files (#145) and used a USB network adapter. With a bus ceiling around 200 Mbit/s raw, that is roughly what to expect.

## Driver settings and other knobs

| Setting | Value | Changeable? |
|---|---|---|
| `ps_on` (power save) | on | load time only |
| `dpsm` | off on the device (the module default is on) | load time only |
| `ht`, `vht`, `he` | all on | load time only |
| `use_80` | on | load time only |
| `nss` (spatial streams) | 1 | it's a 1 × 1 chip |
| `tx_lft` | 1000 | the only one writable at runtime |
| Kernel `CFG80211_DEFAULT_PS` | yes | |

Other configuration:

- **Regulatory domain** comes from the time zone. A vendor tool (`dom2reg`) maps the time zone to a country code and sends it over nl80211. The regulatory database is signed. Set the right time zone if 5 GHz channels go missing.
- **Wi-Fi Direct (Miracast) group owner** is not allowed on 5,170 to 5,740 MHz (`p2p_no_go_freq`), which covers the UNII-1, UNII-2 and UNII-2e bands. Screen mirroring then falls back to other channels.
- **Weak networks are hidden.** `filter_rssi=-75` in the supplicant overlay filters out access points weaker than −75 dBm. If your router is far away and doesn't show up, that's why.
- **Wake on wireless:** `wowlan_triggers=any`.

## MAC addresses

The MAC addresses come from a small kernel module, `sunxi_addr`, and not from the Wi-Fi chip itself:

1. If the bootloader passes an `addr_<name>` string in the device tree, it uses that.
2. Otherwise it derives the address from the SoC's unique 16-byte chip ID (SID) with HMAC-SHA256, sliced per interface (Wi-Fi, Bluetooth, Ethernet), with the two lowest bits of the first byte cleared.
3. Otherwise it picks a random one.

The bootloader environment does pass a `wifi_mac=` value on the kernel command line, but it is empty and the module never reads the command line anyway. The Wi-Fi driver takes the address from `get_custom_mac_address`; Bluetooth reads `/sys/class/addr_mgt/addr_bt`.

What this means in practice: if the SID path is used (our inference is that it is), the MAC is stable, unique to the device and survives reflashes. Before you boot a different kernel, record the output of `/sys/class/addr_mgt/summary` so you can set the same addresses again. Don't post it publicly.

## Bluetooth

- Bluetooth runs over UART (`/dev/ttyS1`, 1.5 Mbaud), with a vendor patch loaded into the chip at start (8800D80 patch from December 2024).
- Low-power control (`aic8800_btlpm`) exposes `/proc/bluetooth/sleep/lpm` and `btwrite`, both restricted to the bluetooth user and the net_bt_admin group.
- The supplied remote is a **Bluetooth LE** remote once Android is running. IR is used for power-on.
- **Bluetooth speaker mode** (the projector acting as a speaker for your phone) is a complete vendor feature, but it **turns Wi-Fi off**, which also cuts ADB over Wi-Fi. A property (`persist.sys.fan_off_in_bt`) allows it to switch the fan off too.
- Community note: on a related HY310 firmware, hiding (not disabling) the vendor app `com.htc.hyk_test` broke Bluetooth remote reconnection after a reboot. If you debloat, disable that package rather than hiding it, and test the remote after each change.

## Security notes

The Wi-Fi driver was written for factory testing first and for safety second. What we found, all from the firmware itself:

- **Factory commands through a private ioctl.** `SIOCDEVPRIVATE+1` reaches a handler with RF-test and factory commands: set Tx power, set crystal trim, set the Wi-Fi and Bluetooth MAC, and read/write the chip's **efuses**. Efuse writes are permanent. The driver itself checks no permission at all. The only guard is the kernel's CAP_NET_ADMIN check for this ioctl family (as in upstream Linux 5.4). Normal apps don't have that. A root process does.
- Other private ioctls only print to the kernel log. The old Wireless Extensions interface is off.
- The driver's debugfs files are root-only.
- The vendor init script sets **world-writable** permissions (0666) on `sunxi-wlan/rf-ctrl/power_state`, `scan_device` and the AIC rfkill `state`/`type` files. `power_state` checks CAP_NET_ADMIN in code. `scan_device` has no check and triggers an SDIO rescan. These nodes carry the generic sysfs SELinux label, so apps should be blocked by policy. On our unit SELinux runs permissive from the factory, so "should be" is doing a lot of work in that sentence.
- The detection properties (`persist.log.tag.*`) use a property type that `adb shell` can set. Changing them makes init load another vendor's modules. `wl_info` rewrites them at the next boot.
- **CVEs.** We found no public CVE for the AIC8800 or the rwnx driver (searched 2026-12-01). The kernel's cfg80211 (5.4.99) predates the fixes for CVE-2022-41674, CVE-2022-42720 and CVE-2022-42721, which are in the scan code and also apply to full-MAC drivers like this one. Whether the vendor backported the fixes is unknown.

## Newer firmware: why we didn't install it

Newer Magcubic builds for the H726 platform ship a newer AIC8800D80 firmware set (April 2026). Since our chip is a D80, that firmware is in principle applicable. We decided **not** to deploy it (2026-12-02):

- The driver on our firmware and the firmware file format would have to match. A mismatch risks a dead Wi-Fi chip.
- Dead Wi-Fi on this box means no ADB over the network, which is how we work on it.
- Our measurements show no problem it would fix: the link is fine, latency is fine, the bus is the limit.

A driver port for speed alone isn't needed either. If you try it anyway, have a USB recovery path (a USB-A to USB-A cable and FEL) ready first.

## Mainline Linux

The mainline Linux project for H713 projectors (well0nez/allwinner-h713-linux) lists the **AIC8800D80 and its Bluetooth as working** on the HY310, which uses the same Wi-Fi pins as our HY450. So Wi-Fi is not a blocker for a future mainline port. Our port status is on [mainline-linux.md](mainline-linux.md).

## Practical tips

- **Router at 80 MHz** on 5 GHz gives the best link rate. Expect the bus to cap real throughput around 200 Mbit/s raw.
- **Keep power saving on.** It costs nothing measurable here.
- **Correct time zone** sets the right regulatory domain.
- **Far router?** Anything weaker than −75 dBm is hidden by design.
- **Copying big files:** a USB network adapter can help (4PDA #145).
- **Before experiments that might break Wi-Fi**, make sure you have another way in (USB A-to-A cable for FEL or fastboot), because Wi-Fi is also your ADB link.
- **Before switching kernels**, save `/sys/class/addr_mgt/summary` privately.
- **Captive-portal check:** on a related H726 model, the firmware's connectivity-check URL points to a Chinese endpoint, which can show "no Internet" in Europe. You can see yours with `settings get global captive_portal_https_url`. We haven't checked whether ours does the same.

Device safety rules, as always when you start changing system files: make a full eMMC backup first, never switch the A/B slot by hand, never run `fastboot oem lock`, never hand-edit the env partitions, and only flash images built for the board `h716m-tuna_p3`.

## Raw notes and sources

Our raw wiki notes:

- [../docs/wireless.md](../docs/wireless.md): the full Wi-Fi/BT notes this page is based on.
- [../docs/hardware.md](../docs/hardware.md): chip confirmation (2026-12-02 measurements).
- [../docs/device.md](../docs/device.md): device identity.
- [../docs/community-4pda.md](../docs/community-4pda.md): community reports (slow Wi-Fi, XDA Wi-Fi 5 claim, mainline status).
- [../docs/log.md](../docs/log.md): dated entries, including the decision not to deploy the April 2026 firmware.

Related guide pages: [hardware.md](hardware.md).

External:

- well0nez/allwinner-h713-linux (mainline Linux, AIC8800D80 support on the HY310): https://github.com/well0nez/allwinner-h713-linux
- XDA, "[BETA] Android TV and Root Tutorial for AllWinner H713 projectors" (thread 4744020), Wi-Fi 5 claim.
- 4PDA, "Magcubic HY450 [Android]" thread, post #145: https://4pda.to/forum/index.php?showtopic=1102310
- FloForge, "HY350 Max CleanRom" (captive-portal note, H726): https://floforge.fr/en/articles/hy350-max-cleanrom/
- probonopd/china-android-tv-deshittify (hyk_test and Bluetooth remote note, HY310): https://github.com/probonopd/china-android-tv-deshittify

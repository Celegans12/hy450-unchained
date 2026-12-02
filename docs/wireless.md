# Wi-Fi and Bluetooth (offline RE, 2026-12-01)

Scripts and raw output: `re/drivers-wifi/` (01–15 `.sh`/`.out`). [C] = confirmed in binaries/configs, [I] = inferred.

## Chip and driver selection
- Fitted chip: AIC8800 family on SDIO (sdc1, `wlan_busnum=1`), BT over UART `/dev/ttyS1` at 1.5 Mbaud [C config]. **Confirmed 2026-12-02: AIC8800D80** (SDIO c8a1:0082 + c8a1:0182, driver log "matched chip: aic8800d80"). The April-2026 D80 firmware set from the H726 builds is therefore applicable (re/newdrivers/REPORT.md).
- Detection: `wl_info` (`/vendor/bin/hw/wireless_hwinfo`, root, NET_ADMIN) powers the slot through `sunxi-wlan/rf-ctrl`, reads the SDIO/USB ID, matches a built-in table plus `/vendor/etc/hwinfo.conf`, and sets `persist.log.tag.{wlan_vendor,bluetooth_vendor,module_info,bluetooth_support}` [C]. The AIC rows are 5449:0145 and c8a1:c08d → `aic8800`, c8a1:0182 → `aic8800d80`, all using driver `aic8800_fdrv` and vendor `aic` [C].
- `bluetooth_vendor=aic` → init insmods `aic8800_bsp` and `aic8800_btlpm assert_level=3`. The rc also names `aic8800_btusb.ko`, which does not exist [C]. The Wi-Fi HAL (`libwifi-hal.so`, SYS_MODULE cap) then `finit_module`s `/vendor/lib/modules/aic8800_fdrv.ko` [C strings].
- `/vendor/lib/modules/modules.load` is not consumed. The other wireless modules (Realtek 8188fu/8723du/88x2bs/88x2cu, rtk_btusb, rtl_btlpm, atbm602x, sprdwl_ng, uwe5622, sprdbt_tty, xr819, xradio_btlpm, wireless_switch) only load if detection picks that vendor, e.g. if a USB dongle is present at boot [I]. `sunxi_addr` is first-stage loaded from vendor_boot [C].

## Versions
- aic8800_fdrv `20250225-004-6.4.3.0` (RivieraWaves rwnx base); aic8800_bsp `aic-bsp-compatible(sdio)-20250225-001`; aic8800_btlpm `aic-btlpm-20220429-010` (1.3.3); sunxi_addr v1.0.11. All built in the Hotack H713_SDK_V1.3 tree [C].
- BT patch builds: 8800D80 u02 git 6db5c01 (2024-12-24); 8800DC u02 git a537393 (2024-11-26) [C]. The Wi-Fi fmacfw blobs carry no version string. The OTA left them unchanged.

## Interfaces and exposure
- `SIOCDEVPRIVATE+1` → `android_priv_cmd` → `handle_private_cmd`: RF-test and factory commands (SET_TX/SET_POWER/SET_XTAL_CAP/SET_MAC_ADDR/SET_BT_MAC_ADDR/RDWR_EFUSE_*, i.e. **permanent efuse writes**). There is no capability check in the driver [C]. The kernel's CAP_NET_ADMIN gate for SIOCDEVPRIVATE is the only guard [I, upstream 5.4]. Other private ioctls only printk. WEXT is off [C].
- rwnx debugfs files are 0400/0600/0200 (root only) [C]. btlpm `/proc/bluetooth/sleep/{lpm,btwrite}` are 0660 bluetooth:net_bt_admin [C].
- rc sets 0666 on `sunxi-wlan/rf-ctrl/{power_state,scan_device}` and `aic-bsp/rfkill/rfkill1/{state,type}` [C]. `power_state` checks CAP_NET_ADMIN in code [C]. `scan_device` has no check and triggers an SDIO rescan [C]. These nodes carry the generic sysfs label, so apps are blocked by SELinux [I].
- `persist.log.tag.*` uses the AOSP `log_tag_prop` type, which `adb shell` can set [I]. Changing it makes init insmod another vendor's modules. wl_info overwrites it at each boot.
- No public CVE was found for AIC8800/rwnx (searched 2026-12-01). Kernel 5.4.99 cfg80211 predates the fixes for CVE-2022-41674/42720/42721 (scan.c, which also applies to FullMAC drivers) [I: vendor backports unknown].

## Performance knobs
- fdrv defaults: ps_on=1, dpsm=1, ht/vht/he on, use_80=1, nss=1, tx_lft=1000 [C modinfo]. Kernel `CFG80211_DEFAULT_PS=y` [C].
- Regulatory: `dom2reg` maps the timezone to an alpha2 code and sends it over nl80211. The regdb is signed [C].
- `p2p_supplicant_overlay.conf`: `p2p_no_go_freq=5170-5740` (no P2P GO on UNII-1/2/2e), `wowlan_triggers=any`. `wpa_supplicant_overlay.conf`: `filter_rssi=-75` [C].
- Tx power: `aic_userconfig_8800d80.txt` (2.4 + 5 GHz) and `_8800dc.txt` (2.4 GHz only). `wifi_board_config.ini` / `wifi_2355b001_1ant.ini` belong to other chips [I].

## MAC
- `addr_mgt` DT: `type_addr_{wifi,bt,eth}=0` (auto). sunxi_addr tries, in order: a DT string `addr_<name>` (U-Boot fixup), then HMAC-SHA256 of the 16-byte SoC chip ID (SID) sliced per interface, with the first octet's low 2 bits cleared, then random [C code / I order]. The env passes `wifi_mac=${wifi_mac}` on the cmdline, but that value is empty in the backup and the module never reads the cmdline [C].
- fdrv takes the MAC from `get_custom_mac_address`. BT reads `/sys/class/addr_mgt/addr_bt` [C].
- If the SID path is used, the MAC is stable and device-unique and survives reflashes [I]. Record `/sys/class/addr_mgt/summary` before switching kernels.

## Measured performance (2026-12-02) [C, device-audit/wifi-state.txt, wifi-ps-test.txt]
- Link: Wi-Fi 6, 5260 MHz (ch 52), RSSI −40 dBm, **286 Mbit/s** Tx/Rx (max supported 600). 286 Mbit/s = HE 1SS MCS11 at **40 MHz**: the router uses 40 MHz on this channel; the projector supports 80 MHz (`use_80=Y`). Setting the router to 80 MHz is the only easy link-speed gain.
- Driver params: ps_on=Y, dpsm=N, use_80=Y, nss=1 (1×1 chip), he/vht/ht on; all load-time (0444) except tx_lft.
- **SDIO bus = the real ceiling:** mmc1 4-bit, 50 MHz, 3.3 V signalling (aicbsp disables UHS_DDR50, host max 50 MHz) → about 25 MB/s ≈ 200 Mbit/s raw. True UHS needs 1.8 V I/O, which this board doesn't use. Not worth risking a Wi-Fi outage (= no ADB); streaming needs far less (4K about 25 Mbit/s).
- **Power save does not hurt here:** router ping 40× at 4/s: 3.9 ms avg with power save vs 4.9 ms with `cmd wifi force-low-latency-mode enabled`; at 1/s: 5.0 vs 5.3 ms; similar 20–34 ms spikes in both. Left at default.

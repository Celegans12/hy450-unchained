# HY450 vendor services and init: offline RE (July build), 2026-12-01

[C] = confirmed in the image, [I] = inferred. Scripts are x1–x27.sh. Raw output files are tvserver_methods.txt, tvserver_classes.txt, *.strings, daemons_imports.txt, x3.out and x17.out. Files extracted from the image are in WSL ~/ota-work/julyx/.

## Corrections to the earlier notes
- **IDisplayConfig has no keystone method.** "Transaction 36" doesn't exist. Keystone goes through **SurfaceFlinger transaction 1050**.
- **SELinux lets untrusted apps call tvserver** (find and call). That includes the env and DRM-key methods.
- **Any app, even one with no permissions, can trigger a root copy script.** It does this by sending the unprotected `com.htc.hotel_server_run` broadcast.

## 1. tvserver (/vendor/bin/hw/tvserver, root)
- **Launch:** tvserver.rc, user root, groups root system everybody, class early_hal [C].
- **Interface:** 176 HIDL methods [C].
- **`setPQValue`/`getPQValue(type, value)` type codes:**

| Type | Setting |
|---|---|
| 1 | brightness |
| 2 | contrast |
| 3 | saturation |
| 4 | hue |
| 5 | sharpness |
| 6 | backlight |
| 7 | TNR |
| 8 | SNR |
| 9 | DCI |
| 10 | black extension |
| 11 | gamma |
| 12 | colour temperature |
| 13 | dynamic backlight |
| 15, 16 | test pattern |
| 18 | overscan |
| 20 | HDMI PC mode |
| 21 | aspect ratio |

- **Other picture methods:** setPictureModeByName, getPictureModeList, setGammaRGBValue, setVideoRange, userSetScene.
- **Factory methods:** factorySet* for white balance, panel, overscan, power mode, SSC/DDR, timers and the colour manager.
- **Sources and CEC:** SubDeviceSetSource; HDMI EDID, hotplug and port map; about 30 SubDeviceCEC* methods, including ARC and raw CECSendMessage. There are also ATV and teletext methods, which this device doesn't use.
- **Sensitive methods:** setEnv/getEnv, setMacKey, setHdcpKey, setWidevineKey, removeWidevineKey, setSecureStorageKey, setEdidKey, factoryImportConfig/ExportConfig(type, path).
- **Not in tvserver:** keystone, fan, lamp and projection mode.
- **Where settings are stored:**
  - /data/vendor/tvconfig/: tvpq.db, tvfactorypq.db, pq_picturemode.ini, pq_overscan_config.ini, pqcontrol_*_setting.xml.
  - Defaults come from /vendor/etc/tvconfig/; /oem/etc/tvconfig/ overrides them.
  - /Reserve0: panel_config.ini, pq_colortemp.ini, HDMI_EDID_14/20.bin and advert.bmp, all CRC-protected.
  - The U-Boot env, written by AwEnv::save.
  - /dev/sst_storage.
  - Properties persist.vendor.{arc_port, cec_address, hpd_interval_ms, updatecustompq}.
- **No network and no command injection:** tvserver imports no socket calls and has no system() or popen(). The only system() is in libhalcpucomm (Trid_Util_CPUComm_Reset), and it runs a fixed MipsLoader command [C].
- **Arbitrary root file access [I]:** libtvpq's CSystemCtrl::copyFile only checks that the path isn't empty. Import and export therefore read or write any path as root.
- **Who may call it [C]:** the CIL allows untrusted_app_30_0 (find and call), plus platform, priv and system apps, system_server, the audio HAL, the CEC and tv_input HALs, hwcomposer and btvserver.

## 2. vendor.display.config@1.0 IDisplayConfig
- **34 methods (transactions 1–34) [C]:**
  - 3D layer mode
  - setOverScan
  - screen margin
  - dataspace/HDR
  - EnhanceComponent and SNR
  - aspect ratio and TvAspectRatio
  - setActiveMode and getSupportedModes
  - setPixelFormat, setSource, setDisplayArgs, configHdcp, dumpDebugInfo
- **No keystone method [C].**
- **Keystone is a SurfaceFlinger call [C]:**
  - PhoneWindowManager.efect_tp_correct calls SurfaceFlinger transact(1050) with the interface token "android.ui.ISurfaceComposer".
  - The payload is 8 floats in 0..1, in the order LB, LT, RT, RB. libsurfaceflinger does the warp in getKeyStoneMatrix.
  - The corners are stored in persist.sys.keystone.* and persist.hisi.keystone.*.
  - Only 4-point correction exists.
- **Callers:** dispconfig and hwcdebug (command line), tvserver via libtvpq, AwDisplayConfigManagerProxy in system_server, and awdisplay.

## 3. Init: what can trigger root actions
SELinux is permissive, so an app can set any property that isn't ro.*, including ctl.start [I].

| Trigger | Effect [C] |
|---|---|
| persist.sys.hotelserver_run=1 | Root runs hotel_server.sh. It copies /sdcard/{customer.prop, preinstall/*, config.ini, camprjspe.ini, bootanimation.zip, bootvideo.mp4} into /oem and bootlogo.* into bootloader_a. **init loads /oem/customer.prop at boot.** |
| Broadcast com.htc.hotel_server_run | PhoneWindowManager then sets the property above. **The broadcast is unprotected.** |
| persist.sys.replace_start=1 | Root runs replace_file.sh: `cp -rf /storage/*/resource_update/oem/* /oem/`. This lets a USB stick write into /oem. |
| license_file, cp_oem_config, change.bootlogo, install_start, update_oem/update_bootresource | The target scripts and binaries are missing in July, so these do nothing. |
| Boot completed + boot animation stopped | start_app.sh runs `am start -n` with a value from /oem/spec.ini. Extra arguments can be injected, but not shell commands. |
| Boot completed | preinstall runs as shell and installs `/*/preinstall/*.apk` once. **Combined with hotel_server, this gives a silent APK install.** gmsopt and appsdisable also run. |
| persist.vendor.dbgserver=1 | Starts the root TCP dbgserver, which gives i2c, /dev/hidtvreg and register access. The port is unknown. |
| persist.debug.console=1 | Gives a serial console shell. |
| persist.debug.logpersistd=true | Writes logs to /sdcard/awlog. |
| debug.crashdump.enable | Enables crashdump and sets panic to 0. |

**Other init issues:**
- **Broken service block:** `service bleaudiod` sits inside `on post-fs-data`. The `class_reset_post_data core/hal` lines that follow are therefore parsed as service options and dropped.
- **chmod 777:** /oem (FAT, so probably no effect), /vendor/zeasn, the LED sysfs, /data/unisoc_dbg, the eshare setting.xml, /dev/video*, /dev/motor0, /dev/motor_limiter and the fan pwm1.
- **Dead start:** preeshare is started, but no such service is defined.
- **Permission-grant files:** PrjScreen reads /oem/etc/grant_permission_apps.ini, allow_skip_permissions_review.ini and porvider_whitelist.ini before the system copies. Planting these files grants permissions silently.

## 4. Non-AOSP daemons
| Binary | Role / exposure |
|---|---|
| /system/bin/wifi | su binary, setuid 06755 [C] |
| qw --daemon (root) | koush Superuser daemon; auto-allows root, system and radio users, so any system-uid app gets root [C] |
| systemmixservice (root, softwinner.systemmix) | setproperty, getFileData/putFileData (read or write **any file as root**), mount/umount, logo and bootanimation. Policy allows platform and system apps; with SELinux permissive, any app [I] |
| isomountservice | Loop-mounts ISO/UDF images to /mnt/bluray (root) |
| gpioservice | GPIO and LED control (root) |
| multi_ir, multi_ir_vendor | IR input (root) |
| usbd | USB setup (root) |
| treadahead | Readahead (root) |
| dom2reg, wl_info | Wi-Fi region and info (root, run once) |
| vohci | Bluetooth voice remote |
| svp-suspend | Suspend helper |
| bt_test (has a socket), wifi_test, sst_test_v2 (calls system()) | Test tools |
| iosimu, iperf/iperf3, tcpdump, nfsprobe | Network and test tools |
| kmsgd, awlogd | Log daemons |

## 5. Sound trigger stub (TCP 14035)
- **Identity [C]:** the AOSP stub, branded "SUNXI Sound Trigger stub HAL".
- **Console commands:** ls, trig, abort, fail, update, send_event, clear, close, end.
- **audio.primary.ares.so doesn't link it [C].** Sound trigger 2.0–2.3 is an optional interface [I].
- **The VINTF manifest still declares** soundtrigger@2.0::ISoundTriggerHw/default. Removing only the library could leave system_server waiting for it [I].
- **Safe options:**
  - keep the firewall rule; or
  - hide the library **and** overlay a manifest without that entry.

## 6. Features we can use
- **Picture:** ITvServer.getService() through a stub interface recovered with jadx. Calls: setPQValue, setPictureModeByName, setGammaRGBValue, factorySetWBValue, setVideoRange.
- **Keystone:**
  - SurfaceFlinger 1050 with 8 floats, plus the persist.sys.keystone.* properties.
  - Auto keystone is triggered by the android.intent.hotack_keystone broadcast. It is protected, but a system-uid app can send it.
- **Projection mode:** persist.sys.panelvalue plus the android.intent.projective_mode broadcast. PrjScreen.store_prj_mode_to_reserve saves it.
- **Lamp:**
  - PrjScreen.set_bright/set_brightness_level, which uses persist.sys.prj.brightness and /sys/class/backlight/tv/brightness; or
  - PQ type 6 (backlight) and type 13 (dynamic backlight).
- **Fan:** PrjScreen.set_fan_mode/level, or speedlevel. The fan isn't PWM-wired, so this has no real effect.
- **HDMI and CEC:**
  - SubDeviceSetSource switches source.
  - SubDeviceSetMonitorCallback reports hotplug, which is enough to build HDMI auto-switch.
  - SubDeviceHDMISetEDIDVersion sets the EDID version.
  - CEC works through the standard HdmiControlService or the SubDeviceCEC* methods.
- **Audio:** AudioManager.setParameters with these keys:
  - audio_mode 0–4
  - geq_band (7 bands)
  - peq_*
  - surround_mode
  - avc_*
  - **spk_delay/owa_delay** (lip-sync)
  - balance_speaker

## Mod opportunities (value/risk ranked)
1. **Close the root triggers.** In post-fs-data, reset these properties: persist.sys.hotelserver_run, replace_start, license_file, cp_oem_config, install_start and persist.vendor.dbgserver. Overlay no-op versions of hotel_server.sh and replace_file.sh. High value, low risk.
2. **Remove the other root paths.** The `wifi` su binary and `qw` are already handled by the module. **Also handle systemmixservice:** it gives any-file root read/write.
3. **Port 14035:** keep the firewall, or remove both the library and its manifest entry.
4. **Watch /oem:** customer.prop, preinstall/ and etc/*.ini.
5. **User features:** lip-sync and EQ, picture modes and PQ, a 4-point keystone UI, and HDMI auto-switch.

## Do not touch
- **These tvserver methods:**
  - setEnv
  - the key setters (Mac, Hdcp, Widevine, SecureStorage, Edid) and removeWidevineKey
  - factorySetDDRValue, factorySetPanelValue, factoryResetPanelSettings
  - factoryImportConfig
  - setBootLogo
- **Storage:** /Reserve0 (CRC-protected), and the bootloader_a and env partitions.
- **Fan broadcast:** the com.htc.set_fan_power broadcast. It is **unprotected, so any app can cut the fan and the device will power off** [I].

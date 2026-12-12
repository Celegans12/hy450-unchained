# Projection mode (front / rear / ceiling) for our Android 17 (2026-12-12)

State: **code written; kernel module (0930) and APKs (HY450Keystone, TvSettings+0057) built 2026-12-12; not yet run on the device.**
Labels: [C] confirmed from code/bytes, [I] inferred.

## How stock does it [C]
Chain, top to bottom (July firmware):
1. **MagcubicOS** `ProjectActivity.updateProjectMode()` (re/vendor-apps/src/magcubicos/ProjectActivity.java:668):
   `AwTvDisplayManager.factorySetPanelValue(E_AW_PANEL_CONFIG_MIRROR, mode)` + `persist.sys.panelvalue=mode`,
   then remaps the keystone corners (`KeystoneUtils.setKeystoneNormalXY(old, new)`) and, with auto keystone on,
   broadcasts `android.intent.projective_mode`. Menu order (string resources project_mode_1..4): 0 "Front
   projection", 1 "Rear front projection", 2 "Front ceiling projection", 3 "Rear ceiling projection".
2. **AwTvDisplayManager** -> HIDL `vendor.aw.homlet.tvsystem.tvserver@1.0` `factorySetPanelValue` -> tvserver
   -> **libtvpq.so `PanelControl::doSetLvdsMirrorMode(int mode, int*)`** (0x1e114). With the panel config's
   `MirrorMode` = 0 (ours) it maps menu -> firmware word **0->0, 1->1, 2->3, 3->2** and a UI flag 0,0,1,1, then
   calls `THal_Vp_Wce_SetMirrorMode(word)` and `PanelControl::doSetLvdsOSDVMirror(flag)`.
   (Other MirrorMode values combine with the menu in a table; irrelevant here.)
3. **libhaldisplay.so `THal_Vp_Wce_SetMirrorMode(word)`**: by-name RPC over `Trid_Util_CPUComm_Call`, one argument
   word (params[0] = 1, params[1] = word). Component id = crc32 seed 0x123456 of
   `"THal_Vp_Wce_SetMirrorMode_1_000"` (our kernel's `cpu_comm_name2id`).
4. **display.bin** (re/afbc/decomp/display.bin.c): handler 0x8b14c384 -> `AppTopSetMirrorMode` posts event 5 ->
   `OnCommonEvent` -> window manager `SetMirrorMode` (+0x30) and `WCETop` (+0x3fc). The WCE takes
   **horizontal = (word & ~2) == 1, vertical = word - 2 < 2**, i.e. **bit 0 = H mirror, bit 1 = V flip**; the
   NR window node reads the video bottom-up (`m_v_mirror_on`). Boot value: `sys:panel:mirror_mode` /
   `tse:mirror_mode` from the panel config (`MirrorMode 0`).
5. **UI (OSD) vertical flip**: `doSetLvdsOSDVMirror(flag)` opens `/dev/ge2d` and calls ioctl **0x4640** with
   {osd 0, flag} and {osd 1, flag} -> ge2d_dev.ko `tgd_set_vmirror` stores `g_vmirror_enable[osd]`;
   `tgd_put_plane_info` then clears **bits 3:2 of the RGB channel's CTRL 0x05600140** and sets **bit 3** when the
   flag is on, buffer address unchanged. 0x05600140 = `[ge2d_dev]+0x30` (set in tgd_set_vinterpolation) = our
   afbd driver's `AFBD_CTRL`. Bit 2's meaning is unknown (stock only clears it).
   So the firmware mirrors H for the whole output and V for the video; the UI channel needs its own V flip.

| Mode (menu) | firmware word | UI CTRL bit 3 | picture |
|---|---|---|---|
| Front (table) | 0 | 0 | normal |
| Rear | 1 (H) | 0 | mirrored left-right |
| Ceiling, front | 3 (H+V) | 1 | turned 180 deg |
| Ceiling, rear | 2 (V) | 1 | flipped top-bottom |

Note: `/Reserve0/prj_mode` is the brightness/fan device mode (reverse-engineering.md), not this.

## Our implementation
- **Kernel patch 0930** (`drm/h713-afbd: projection mode`, series after 0925; copy in
  mods/mainline-hy450/patches-av1): sysfs `/sys/devices/platform/soc/5600000.display/projection`
  = `front|rear|ceiling|ceiling-rear` or `0..3` (mirror word). Store: UI CTRL bits into `rgb_ctrl_active` + the live
  word (latched with READY if armed; `set_source` keeps them on every commit), then the firmware RPC on a work item
  (retries 30 x 1 s on -EAGAIN/-EBUSY/-ENODEV/-ETIMEDOUT; re-applied 1.5 s after a firmware restart via the
  cpu_comm firmware notifier). Read: `<name> mirror=<n> fw=<result> ctrl=<CTRL>`. Test knob
  `projection_osd_bits` = `auto` or 0..3 forced into CTRL bits 3:2. Probe ignores bits 3:2 in the handoff check
  (module reload after a flip). afbd now depends on hy310-cpu-comm (modules.dep; init already loads it first).
  Built: `~/build/h713/projection-build/afbd/sun50i-h713-afbd.ko` (sha256 dd128ed5..., copy in tools/projection/).
  Make script: mods/projection/kernel/make_0930.sh.
- **Persistence**: `persist.sys.hy450.projection` (system property, set by the app as system uid). Vendor init
  `keystone/init/init.hy450.projection.rc` writes the sysfs at boot (when persistent properties load) and on
  change; one trigger per value. Unset = front, nothing written. Not env/Reserve0.
- **UI**: `ProjectionActivity` in **HY450Keystone** (same system-uid, persistent app as keystone): side panel with
  the four modes + "Keystone correction" link. OK applies at once; a new mode must be confirmed with OK within
  15 s or the old one comes back (so a wrong choice undoes itself). Opened from **Settings -> Device Preferences
  -> Projection** (Android patch **0057**, packages/apps/TvSettings `res/xml/device.xml`, one Preference with
  intent `org.hy450.keystone.PROJECTION`; our TvSettings flavor is Classic -> device.xml), from the launcher's
  settings row (LEANBACK_SETTINGS), or `am start -a org.hy450.keystone.PROJECTION`.
  - Chosen over a partner-customization APK (TvSettings `com.tv.settings.action.PARTNER_CUSTOMIZATION`): that
    one must restate the order of every key on the screen or the screen loses entries; one XML hunk is simpler.
- **Keystone**: the warp is drawn in SurfaceFlinger before the hardware mirror, so on a mode change the manual
  corners are remapped (H: left<->right, V: top<->bottom; stock does the same) and the correction stays where it
  is on the wall. Auto keystone needs no change [I]: the tilt correction is left-right symmetric, and turned
  upside down (roll 180 deg) the accelerometer's forward axis keeps its sign while sqrt(side^2+up^2) is unchanged,
  so the computed correction is right in room coordinates. To verify on the ceiling/table test.
- Not covered: the boot logo and the U-Boot stage (front until Android applies the mode).

## Open [I]
- Whether the firmware's H mirror covers the UI channel in our setup (stock relies on it). If the UI stays
  unmirrored in "rear": try `projection_osd_bits` 1 (bit 2) as the UI's H flip.
- Whether CTRL bit 3 needs the buffer address moved to the last line (stock does not move it).
- Whether a runtime switch disturbs the video plane / HDMI ring (firmware rebuilds its window chain).
- SELinux enforcing later: vendor_init writes the afbd sysfs (label it, e.g. `sysfs_hy450_display`).

## Test plan
See the report in log.md 2026-12-12 and `tools/projection/` (projtest.ko for a test without replacing the
display driver; the patched afbd module for the full path).

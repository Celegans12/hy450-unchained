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
- Whether the firmware's H mirror covers the UI channel in our setup (stock relies on it). Stage A: not on the home
  screen, and CTRL bit 2 is no H flip. Next: "UI horizontal mirror research (2026-12-12 night)" below (0x051C00A0).
- Whether CTRL bit 3 needs the buffer address moved to the last line (stock does not move it).
- Whether a runtime switch disturbs the video plane / HDMI ring (firmware rebuilds its window chain).
- SELinux enforcing later: vendor_init writes the afbd sysfs (label it, e.g. `sysfs_hy450_display`).

## Test plan
See the report in log.md 2026-12-12 and `tools/projection/` (projtest.ko for a test without replacing the
display driver; the patched afbd module for the full path).

## Live test stage A (2026-12-12 02:40, user watching the panel) [C]
- Firmware `THal_Vp_Wce_SetMirrorMode` (projtest `fw`): word 1 mirrors the **video** left-right, word 2 flips the
  **video** upside down (seen with HEVC playing). The **UI is not affected** by the firmware in our setup (fw 1 on the
  home screen: no mirror).
- AFBD CTRL 0x05600140: **bit 3 flips the UI upside down** (03001909; works). Bit 2 (03001905) and bits 3+2
  (0300190d): **no horizontal mirror** of the UI (bit 3+2 = only upside down).
- So: front OK; **ceiling rear (fw 2 + bit 3) fully covered**; **rear and ceiling front still need a UI left-right
  mirror**. Next: find stock's UI horizontal path (stock mirrors its UI; ours bypasses the WCE mirror) in the display
  driver/firmware RE; fallback: mirror the UI in SurfaceFlinger via the keystone warp (left/right corners swapped,
  GPU composition only in those modes). Test module unloaded afterwards.

## UI horizontal mirror research (2026-12-12 night, offline) [C] code / [I] where marked
Question: how does stock mirror its UI left-right (rear, ceiling-front)? Searched: ge2d_dev.ko (re/projection/ge2d.c),
libtvpq PanelControl (re/projection/tvpq_panel.c), hwcomposer.ares.so, display.bin (re/afbc/decomp/display.bin.c),
the TSE database, LogoRegData.bin, PhoneWindowManager, upstream doku (~/build/h713/doku/129-plan-keystone.md).
- **Stock has no UI-specific H path anywhere.** libtvpq `doSetLvdsMirrorMode` = firmware word + `doSetLvdsOSDVMirror`
  (V only); ge2d has only `tgd_set_vmirror` (CTRL bit 3); the vendor HWC just puts SurfaceFlinger's client target on
  OSD 1 (`setupOsdLayerConfig`, no transform); PhoneWindowManager only remaps keystone corners per
  `persist.sys.panelvalue`. So the UI's H mirror in stock, if it exists, must come from the firmware's word. Note: that
  stock really shows a mirrored UI in "rear" was never observed by us (stock is gone from the eMMC) - it is inferred.
- **The firmware's only H-mirror register is the panel block's 0x051C00A0 bit 0** [C]: `PanelWinNode::WriteReg`
  (FUN_8b1a5158) writes `0xba1c00a0 = (old & ~1) | flag` (MIPS 0xba.. = ARM 0x05..), flag = node+0x10 = WCE mirror
  `(word & ~2) == 1`; with it set `CalcWindow` moves the window start by one and the NR output starts one line
  earlier (`CalcNROutputVdeStart(..., h_mirror)`: -1) - the timing of a line-reversal stage. HY310 RE agrees
  ("kippt V in 0x05600010 [3:2] und H in 0x051C00A0 Bit 0"). Video V = AFBD video CTRL 0x05600010 bit 3 (FUN_8b1a3b10),
  the same bit as the UI's. WriteReg runs only on a window update (flag bit 23), i.e. when a video source window
  is (re)configured.
- **Why stage A may have missed it** [I]: `fw 1` on the home screen triggers no window update, so 0x051C00A0 was
  probably never written; with HEVC playing it was (video mirrored), but nobody looked at UI drawn over the video.
  Stock ge2d places the OSD (panel timing sync 0x0520002c/34) from 0x051C00BC/C0 - the words the same WriteReg
  writes - so the UI's timing is tied to that window (supports, does not prove, that the UI passes the stage).
  Counter-hint: ge2d moves the OSD one line up for H mirror only in fast-logo mode (OSD blended in 0x05280080), not
  in the normal panel-blender path (0x051C006C).
- Other places looked at: output mix 0x058C0000 (stock boot value 0x10000040, bit 28 = RGB channel alone, would bypass
  the panel block's mix; HY450's DT has no "mix" window, our driver never writes it); panel blender OSD1 words
  0x051C006C/70 and the OSD position block 0x051C019C..; RGB plane block 0x0524C000 (ctrl 0x00fc0202, +0x1c format);
  TSE database has a `MirrorType` enum (HVNoMirror/H_Mirror/V_Mirror/HV_Mirror) for boot tables (format not parsed);
  AFBD negative stride / reversed read: no trace in any vendor code (bit 2 of CTRL is the only unknown, tested: nothing).
- Stock ge2d strobes 0x051C0010 bits 24:23 (0-1-0) before every OSD update: probably the panel block's update strobe.

Ranking (confidence that it mirrors the UI):
| # | Candidate | Confidence | Test |
|---|---|---|---|
| C1 | panel block 0x051C00A0 bit 0 written directly (+ strobe variant) | medium | TEST-hmirror.md steps 1-2 |
| C2 | C1 + output mix 0x058C0000 bit 28 cleared (UI through the panel block's mix) | low-medium | step 3 |
| C3 | UI words in the panel block (selector spare bits, OSD1 position block) | low | step 4 (bit scan, auto-revert) |
| C4 | RGB plane block 0x0524C000/18 and AFBD CTRL bits 7:4 | low | step 5 (bit scan) |
| - | AFBD reversed read / negative stride | very low, not tested (reader could stall) | - |

Live kit (nothing run): `tools/projection/TEST-hmirror.md`, `hmirror_test.sh`, `hmirtest/hmirtest.c` (peek/poke on six
display windows with restore on rmmod, `try` = auto-revert after N s, `fw` RPC, `pulse` strobe; build with
`hmirtest/make_hmirtest.sh`, needs the podman container: not built yet because the AOSP build was running).

**Fallback, ready, not applied** (`mods/android-hy450/patches-pending/`):
- `0022-surfaceflinger-keystone-projection-mirror-h.patch` (frameworks/native, on top of 0020/0021; dry-run against the
  current ~/aosp17 files gives exactly the intended result): SurfaceFlinger folds a left-right mirror into the keystone
  matrix, M = F*K with F: x -> (L+R)-x, i.e. after the warp, where a hardware mirror would sit, so
  Projection.remap's corner swap stays right. Transaction 1052 (i32 1/0, -1 = read; replies the state); at boot
  persist.sys.hy450.projection = rear|ceiling turns it on. While on, the front display is GPU-composed (as with keystone
  on): no V8 video plane / HDMI direct in those two modes. V stays in hardware (UI bit 3 + firmware V).
- `app-hy450keystone-projection-mirror.patch` (apply in mods/android-hy450): `Keystone.applyMirror()` (1052) called
  from `Projection.set()` (so the 15 s revert also reverts the mirror).
- Integration: move 0022 to patches/, add `[0022]=frameworks/native` to REPO in re/newos/161_install_hy450_tree.sh,
  apply the app patch, build surfaceflinger + HY450Keystone (or the image). Test: `service call SurfaceFlinger 1052 i32 1`
  -> launcher mirrored, `dumpsys SurfaceFlinger | grep keystoneMirrorH`; then the Projection screen in each mode.
  Drop it again if C1-C4 finds the hardware bit.

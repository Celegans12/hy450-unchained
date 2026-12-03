# Android 17 device tree for the Magcubic HY450

`device/magcubic/hy450` is the AOSP product `aosp_hy450_tv` (Android TV 17, arm64 only, low-RAM).
It is derived from raspberry-vanilla's `aosp_rpi5_tv` (KonstaKANG) and reuses that tree's generic HALs
through a Soong namespace import, so `device/brcm/rpi5` must be present (it is, with their manifests).

`device/magcubic/hy450-kernel` is filled by `re/newos/160_stage_kernel.sh`: the mainline 6.18 kernel with
the Android fragment (`re/newos/149_android_kcfg.sh`), the HY450 DTB, the vendor modules (incl. the AIC8800
Wi-Fi/BT driver from `build.sh aic8800`) and the AIC8800D80 SDIO firmware from the pinned radxa-pkg tarball.

`n2s/` regenerates `external/mesa3d-rpi` with Panfrost next to the Pi drivers (ninja-to-soong,
`re/newos/159_mesa_combined.sh`).

## Build order
1. `re/newos/151_build_android_kernel.sh`, then `build.sh aic8800` with `KERNEL_CONFIG=android`
2. `re/newos/160_stage_kernel.sh` (kernel, DTB, 52 modules, firmware)
3. `re/newos/159_mesa_combined.sh` (combined Pi + Panfrost Mesa)
4. `re/newos/161_install_hy450_tree.sh` (copies 1-3 and this tree into the AOSP checkout)
5. `re/newos/162_aosp_build_hy450.sh` (`lunch aosp_hy450_tv-cp2a-userdebug`)
6. `re/newos/163_make_usb_image.sh` (USB-stick image as a file)
7. `re/newos/165_fel_usb_bootscript.sh` (U-Boot script for the FEL boot: boots the stick, never scans the eMMC)

## Second product: `aosp_hy450_tv_mali` (closed Mali driver)
Same board (`device/magcubic/hy450m` only includes `hy450/BoardConfig.mk`, so it builds into its own `out/`
directory); `HY450_GPU := mali` switches the graphics block of `device.mk`:
- kernel: Arm kbase g29p1 (`mods/kernel/mali/build-g29p1-mainline.sh`, against the Android kernel tree), staged by `160`;
  each product blocklists the other GPU driver, because ueventd loads drivers by modalias and both match the GPU.
- userspace: Rockchip's RK3326 g15p0 `libGLES_mali.so` (GLES, Vulkan, OpenCL). **Not in this repository.** Get it
  yourself and run `re/newos/166_mali_blob_prep.py` on it (renames one NEEDED entry to our adapter).
- gralloc: Arm's reference gralloc for Mali-G31 (`BX304EG31-SW-99005-r54p3-02eac0.tar`, Apache-2.0, free download with
  an Arm account), installed and configured by `re/newos/167_install_arm_gralloc.sh`, with mapper 4 and mapper 5
  built into one `mapper.arm.so`.
- `mali/mapper4_adapter`: `libhy450_mapper4`, the `IMapper::getService()` the blob needs on Android 17 (no
  hwservicemanager). `vendor-mali/`: the prebuilt package and symlinks (installed as `vendor/magcubic/hy450-mali`).

Build: steps 1-4, `167`, then `PRODUCT=aosp_hy450_tv_mali 162` and `A=.../hy450m O=.../hy450-usb-mali.img 163`.

## Layout on the USB stick
Our U-Boot has USB storage, ext4 and `distro_bootcmd` but no Android boot-image support, so `163` unpacks
boot.img into an ext4 partition with `extlinux/extlinux.conf` (same kernel, DTB, ramdisk and cmdline):

| GPT name | Contents |
|---|---|
| `hy450_boot` | ext4: extlinux.conf, Image, DTB, ramdisk (legacy-bootable flag) |
| `hy450_system` | system.img (ext4) |
| `hy450_vendor` | vendor.img (ext4) |
| `hy450_metadata` | empty ext4, 16 MiB |
| `hy450_userdata` | empty ext4, rest of the stick |

`androidboot.boot_devices` lists the three H713 USB controllers, so `/dev/block/by-name/hy450_*` resolve on
the stick. The eMMC is never written.

## Notes
- The wifi HAL only accepts known `BOARD_WLAN_DEVICE` names; `bcmdhd` is kept, the AIC8800 works through nl80211.
- Every Panfrost static library needs `libsync` (`util/libsync.h` includes `android/sync.h`).
- Mesa's per-target `-Werror=pointer-arith -Wgnu-pointer-arith` reject the `void *` arithmetic in
  `panfrost/genxml/decode.h`. Flags common to all modules get hoisted into the defaults (so they come first and
  lose), so `n2s/mesa3d_hy450.rs` adds `-Wno-gnu-pointer-arith -Wno-error=pointer-arith` as `conlyflags` on the
  `libpan*` modules (conlyflags come after cflags).
- Bluetooth: Android has no `hciattach`, so `btattach/hy450_btattach.c` (ours, Apache-2.0) finds the ttyS on
  `2500400.serial`, sends raw HCI_Reset until it is answered, then sets the `N_HCI` line discipline with H4 at
  1.5 MBd + RTS/CTS. Init starts it after `aic8800_fdrv` has loaded (which powers the chip and uploads the patch).
- `sepolicy/file_contexts` must not repeat a path spec from `device/brcm/rpi5/sepolicy` or core sepolicy (the
  build fails with "Multiple same specifications"). The inherited rpi5 labels for `mmcblk0p*` and `sda*` do not fit
  the HY450 (mmcblk0 is the eMMC); fine while permissive, to be replaced before enforcing.
- Do not set `ro.hwui.use_vulkan` in device.mk: core sets it from `TARGET_USES_VULKAN` (BoardConfig.mk) and a second
  assignment fails `vendor/build.prop`.
- Quick checks of single modules: `re/newos/164_aosp_build_targets.sh <modules>` (siso has no `-k`; an unknown
  module name fails with "unknown target <tree>").
- The AIC8800 driver opens its firmware by path; `modules.options` points `aic_fw_path` at `/vendor/etc/firmware/aic8800D80`.
- First boot uses the mainline clock tables (CPU <= 1296 MHz, GPU 600 MHz); the HY450 stock points come later, after a soak test.

Nothing here has run on the projector yet. The first boots are planned over USB FEL with the system on a
USB stick.

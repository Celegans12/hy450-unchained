# Own kernel + own Android (research 2026-12-02)

Question from the user: write our own kernel update / our own Android 14+, best experience on low specs.
Labels: [C] local fact/measurement, [S] external source (date), [I] inference.

## Why not update the vendor kernel in place
- Vendor kernel 5.4.99 (EOL), 32-bit ARM, with ~78 Allwinner options built in [C july.config].
- The DWARF vmlinux gives us their full structure (see "Vendor driver source recovery" below), but a
  rebuilt 5.4 still leaves us on 5.4 and a 32-bit userspace. The CPU (4x Cortex-A53) is 64-bit capable [C].

## Route: mainline Linux 6.18 (well0nez / cstenger H713 project) + own 64-bit Android
- Mainline project HEAD `efc7719` (2026-11-23), v0.97-beta: display, HDMI-in + HDCP, keystone warp (GPU),
  cedrus H.264/HEVC/VP8/VP9 bit-exact behind IOMMU, Wi-Fi (AIC8800), BT, IR, U-Boot/TF-A/crust from source,
  FEL recovery [C]. Verified boards: HY310, HY200-QZ713DF-A1, L018. **HY450 not supported**; every measured
  board has 1 GiB DDR3, our 2 GB never booted there [C]. All code AI-generated, not line-reviewed [C README].
- **Template: raspberry-vanilla** `android-17.0` (AOSP 17, TV product `aosp_rpi5_tv.mk`, 64-bit only, Mesa,
  minigbm gbm_mesa, drm_hwcomposer, ffmpeg_codec2) [S github raspberry-vanilla, 2026-12-02]; KonstaKANG
  LineageOS 24.0 ATV on Pi 5 (2026-11-18, kernel 6.18.62, Mesa 26.3, needs >= 2 GB) [S konstakang.com].
  GloDroid is quiet for Allwinner (last all-sunxi release Android 13) [S GitHub, 2026-12-02].
- GPU: Panfrost on Mali-G31 = GLES 3.1 (+PanVK 1.3 listed, unconformant on G31) [S docs.mesa3d.org 2026-12-02];
  keystone warp 1.78 ms/frame at 1080p [C mainline gpu.md]. Force HWUI to GLES [I].
- Video: AOSP v4l2_codec2 has no stateless support; use ffmpeg_codec2 + FFmpeg V4L2-request hwaccel [S].
- RAM: 64-bit-only build (no zygote32), zram lz4 ~50 %, CMA 128 MB; 2 GB tight but workable [I].
- Hard limits: uncertified -> no Netflix TV app, no banking/integrity apps, no Chromecast built-in;
  YouTube/SmartTube fine; Widevine L3 at best [S Play Integrity docs 2026-12-02, I].

## Projector pieces we would write (Android side)
| Piece | Mainline basis | Android work | Est. |
|---|---|---|---|
| Keystone | h713-warp GPU homography | warp pass in drm_hwcomposer + tilt from STK8BA53 + UI | 3-5 wk |
| HDMI-in | hdmirx V4L2, HDCP, h713-tv ring on video plane | AIDL tv.input HAL + TvInputService + sideband | 5-8 wk |
| Picture/PQ | KMS GAMMA_LUT on the AFBD CRTC (h713-tv ctl drives the video-plane path only) | drm_hwcomposer LUT + HY450Picture panel + HDMI shader: [picture-quality.md](picture-quality.md) (build 2, 2026-12-07) | 3-4 wk |
| Audio / lip-sync | codec-I2S, MSP DSP | AIDL audio HAL on tinyalsa | 2-3 wk |
| IR/BT remote, fan/thermal, focus, power | kernel patches exist | keylayouts, thermal HAL, services | ~5 wk |

## Phases (full-time weeks) [I]
- P0 (1): USB-A to USB-A cable, UART pads, FEL entry, DRAM type/boot0 params from `backup/`.
- P1 (3-6): HY450 board profile; FEL-boot SPL+U-Boot+kernel into RAM, Debian rootfs on USB stick; prove 2 GB
  DRAM, panel 0x30, HDMI-in, Wi-Fi, IR. Upstream the profile.
- P2 (5-8): fork raspberry-vanilla TV product -> panfrost, gbm_mesa, drm_hwcomposer on afbd, input/Wi-Fi/BT/audio.
- P3 (1-2) ATV launcher + MindTheGapps ATV; P4 (3-6) video; P5 (15-22) projector HALs; P6 (3-6) SELinux
  enforcing, A/B OTA, eMMC install via the mainline installer's dump/restore.
- Total ~30-50 weeks. Build host needs ~400 GB disk, 32 GB+ RAM (ours: 843 GB free, 23 GB RAM [C]).

## Safe dev loop (keeps every device rule)
Every test boot goes over FEL into RAM; system/vendor/userdata on a USB stick; eMMC controller disabled in dev
device trees; HDCP/MAC data read from `backup/` copies. Power-cycle = stock Android on slot A, untouched.
No eMMC write until the user approves an install.

### Cable-free option (USB stick) - not yet proven [C code, I feasibility]
- The stock U-Boot runs `update/auto_update.txt` from a FAT32 USB stick on a **normal** power-on (re/bootloader/REPORT.md,
  correction 2026-12-01). The documented use is a full IMAGEWTY flash (`sunxi_flash write update/update.img firmware`):
  that writes the whole eMMC, may wipe HDCP keys/serial (unverified) -> **not** a dev loop.
- But the file is an arbitrary U-Boot script. A script with only load + boot commands (no `sunxi_flash`/`mmc write`)
  could RAM-boot a test system from the stick with no eMMC write. Open questions before relying on it: does the
  92-entry command table have `go`/`bootm`/`fatload usb`; the stock U-Boot is 32-bit (Thumb, 0x4a0xxxxx) and the
  mainline kernel is arm64-only, so the hand-off needs an AArch64 switch through BL31. Offline-checkable from the
  bootloader dump. Even if it works, the A-A cable stays the only recovery when the eMMC boot chain itself is broken.
- **Checked offline 2026-12-02 [C disassembly, `re/bootloader/s30..s34`]:**
  - Stock U-Boot (July, 92 commands) has `usb`, `fatload`, `fdt`, `bootm`, `source`, `mw`/`md`, `sunxi_fel`;
    no `go`/`booti`/`bootz`. `bootm` of a "standalone" uImage works as a generic jump.
  - Stock BL31 (ATF v1.0, AArch64 EL3, 2024-05-22) implements Allwinner `ARM_SVC_RUNNSOS` = SMC `0x8000ff04`
    (arg1 = entry, arg2 = DTB, arg3 = mode). Handler 0x48001b68: mode 0 -> SPSR 0x1d3 (AArch32 SVC, how stock
    boots), **mode 1 -> SPSR 0x3c5 = AArch64 EL1h with x0 = DTB** (the arm64 Linux boot protocol).
  - U-Boot's kernel start (0x4a001548.., "Starting kernel ...") already has this path: SMC 0x8000ff10, then
    `0x8000ff04(entry, dtb, 1)` when gd flag +0x4e9 == 1 (and +0x13c == 0), else a direct 32-bit jump. What sets
    the flag (likely an arm64 image header) is not traced yet; a ~5-instruction standalone stub that issues the SMC
    itself avoids depending on it.
  - => **A cable-free RAM-boot test loop is plausible**: stick script `usb`/`fatload` kernel + DTB + stub,
    `bootm` the stub -> BL31 enters our arm64 kernel. Bonus: stock boot0 has already trained the 2 GB DRAM.
  - Limits: kernel enters EL1 (no KVM; fine), stock BL31 instead of the mainline TF-A (PSCI/SMP, poweroff and the
    HDCP EL3 service may differ -> start single-core), stock SCP/ARISC firmware running.
  - **Correction (2026-12-02, `re/bootloader/s35_autoupd.sh`):** the stick routine 0x4a058c00 is *not* a generic
    script runner. It does `usb reset`, `fatload usb 0 <addr> update/auto_update.txt` (fallback `scripts/...`),
    parses the lines itself and builds fixed templates: `fatload %s 0 0x%x %s;%s %s 0x%x %s` and
    `fatload %s 0 0x%x %s 0x%x 0x%x;%s ...`, special-cases the partition name `firmware` (the IMAGEWTY burn), then
    prints "update finish, going to poweroff the system" (auto_next_work = 3). A line therefore means "load file X
    from the stick, then run <cmd> <arg> <addr> <arg>". Whether `bootm` (or `source`) fits that template is open:
    decompile 0x4a058c00 to get the exact token order before writing any stick file.
  - **Decompiled 2026-12-02 (Ghidra, `re/bootloader/s36_ghidra_uboot.sh`, `out_uboot_autoupdate*.c`):**
    - Script parse: lines split on **space only** (tabs stay inside a token), 64-byte tokens with **no length check**
      (keep each < 64), `#` = comment, `%` = end of file, max 8 tokens/line.
    - Per line: tok3 == `firmware` -> IMAGEWTY burn (never use). Otherwise `fatsize usb 0 <tok2>`; if < 8 MiB:
      run `fatload usb 0 0x45000000 <tok2>;<tok0> <tok1> 0x45000000 <tok3>`, then wait 10 s; >= 8 MiB -> 8 MiB chunks.
      A failing command aborts the remaining lines. After all lines: LED off, `hotack_check_file_status`
      (IMAGEWTY check), then `auto_next_work` (3) -> power off.
    - Before/after the loop only an LED blink timer runs (`sprite_led_gpio`, `/soc/card_boot` `sprite_work_delay`/
      `sprite_err_delay`). **No env, flag or secure-storage write in this path** unless a line names `firmware`.
    - The command string goes through U-Boot's normal parser: `;` separates commands, tabs separate arguments, so
      tok0/tok1 can carry real commands, e.g. `fatload<TAB>usb<TAB>0<TAB>0x40200000<TAB>Image;echo`.
    - Boot recipe (design, untested): line 1-2 load kernel + DTB to their own addresses via tok0; last line
      `bootm 0x45000000 stub.uimg -` with `stub.uimg` = legacy uImage type *standalone*: the stub cleans the D-cache
      (BL31's RUNNSOS turns the EL1 MMU/caches off) and issues SMC `0x8000ff04(entry, dtb, 1)`.
      U-Boot has no `dcache`/`go` commands, so the stub does the cache clean itself.
  - **Before a first try, still to check:** that the auto-update routine (0x4a058c00) writes nothing (env, flags,
    secure storage) before it runs the script, and that the script never contains `sunxi_flash`/`mmc write`/
    `saveenv`/`env`. Dev kernels keep the eMMC controller disabled. Recovery = power-cycle without the stick.

## HY450 board profile for mainline (P1 step 1, written offline 2026-12-02) [C]
Files: `mods/mainline-hy450/` laid out like the mainline repo: `boards/hy450/{README.md,board.env,uboot.config,
kernel.config}`, `u-boot/configs/hy450_defconfig`, `arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts`.
Scripts `re/newos/10..26`.
- **The HY450 is electrically an HY310** (their best-verified board): display.bin is byte-identical to the
  "HY310 (QZ713 V3.1)" row (0x132b18, sha256 16c74a28...2ee9), panel_config.ini is the HY310 raster
  (2128x1120, 143.0016 MHz, 0x30 dual), DRAM PHY tpr11/12 are the HY310's, motor/fan/lamp/Wi-Fi/keys/IR on the
  same pins.
- **Differences:** 2 GiB DDR3 (boot0 para1 0x1104 / para2 0x08000000; U-Boot's dram code computes 2048 MiB from
  para1 through the same path as every verified board; SID clamp 3072 MiB) and the accelerometer (ID 0x87,
  "stk8ba53" = the HY320's "STK8BA58" -> `sensortek,stk8ba58`, mainline 0341).
- `hy450_defconfig` = `hy310_defconfig` with 5 DRAM words + ident. DTB builds offline with dtc (35 257 B), the
  decompiled tree differs from the HY310's in exactly model, compatible and the accelerometer compatible.
- Mainline sources used read-only: device trees rebuilt from the kernel patch series (`re/newos/18_dtsonly.py`
  into `~/tools/bsp/h713-dts`), U-Boot fork sparse clone `~/tools/bsp/uboot-h713` (65d41a8, 2026-11-13), 3 v6.18
  dt-bindings headers from kernel.org in `~/tools/bsp/dtb-inc`.
- Open until first boot: 2 GiB training, HDMI receiver port (0 or 1), AFBD handoff words, accelerometer axes,
  THS calibration (SID+0x14 = 0 here), **CPU/GPU operating points: the inherited table stops at CPU 1296 MHz and
  GPU 600 MHz, our stock unit runs 1512 / 700 MHz** -> HY450 OPPs + 45-min soak (hardware.md, 2026-12-02).

## GPU: closed Mali driver vs Panfrost (research 2026-12-02) [S]
- No public 64-bit Android G31 userspace blob newer than ~2024 with a confirmed version. Best candidate: AOSP
  `device/amlogic/yukawa` (S905X3, G31 MP2) BayLibre vendor package (arm64, AOSP main, kernel 6.1 + mali_kbase.ko,
  gralloc.yukawa + hwc3 drm.meson; package 20241217 pinned, 20251218 newest, 21.4 MB; blob version only readable by
  downloading it). Older in-tree yukawa blob: r16p0.
- Rockchip `libmali-bifrost-g31-g24p0` (JeffyCN/mirrors, 2025-06-25) is aarch64 **Linux only** (gbm/wayland/x11).
- Kernel side (GPL): Arm Bifrost kbase newest seen r54p2 (named in CVE-2026-9040, 2026-09-08, as still *affected*;
  corrected 2026-12-02: no Bifrost fix release is named); Google Nest mirror up to
  r47p0; Rockchip bifrost g29p1 builds on kernels >= 6.13. Blob and kbase must match exactly.
- Arm Android gralloc for Bifrost: r44p1..r51p0 (2023-10 .. 2024-08).
- No Panfrost-vs-blob benchmark on G31 found. H616/H618/H700 Panfrost had GPU power-domain hangs (2025-03); the H713
  project runs Panfrost (gpu.md) with its own GPU clock/DVFS patches (0268-0270).
- Verdict: Panfrost stays the plan; the yukawa package is the one blob worth a look if measurements later show a gap.

### yukawa vendor packages, downloaded and inspected (2026-12-02) [C]
Scripts `re/newos/52..58_yukawa_*.sh`; files in WSL `~/tools/dl/yukawa` (untrusted, nothing executed: the .tgz holds
a self-extracting .sh whose payload starts at line 24, carved with `tail -n +24 | tar xz`).
- **20241217** (AOSP main pin, 70.6 MB, sha512 matches AOSP's `220cdca0…`): Mali blob is **r16p0** (`libGLES_mali_
  default_8a_{32,64}-p-r16p0gralloc1.so`, gondul = G31 and dvalin variants, 40 MB arm64). Older than our stock r20p0,
  built for the vendor `/dev/mali` kbase + Amlogic gralloc1 private-handle ABI. **Dead end** for us.
- **20251218** (newest, 22.4 MB): BayLibre **dropped the Mali blob**. GPU folder now ships prebuilt **Mesa 25.3.0-rc4
  (git-4cc1b13a96) Panfrost** for Android: `libGLES_mesa`, `libgallium_dri`, `vulkan.mesa` (PanVK, ICD api 1.0.3),
  `libgbm_mesa`/`dri_gbm`; props `ro.hardware.egl=mesa`, `ro.hardware.gralloc=minigbm`, `vendor.gralloc.minigbm.backend
  =gbm_mesa`, `ro.hardware.hwcomposer=drm` (drm_hwcomposer). Two builds: a55 and a73, arm64 only, NDK r29, API 35.
- CPU check (llvm-objdump): the only ARMv8.1 instructions are 6 compiler outline-atomic helpers (`__aarch64_cas*`,
  `ldadd*`, `swp*`) behind `__aarch64_have_lse_atomics`, so both builds run on our Cortex-A53.
- Meaning: the vendor that ran the best G31 Android blob switched to the exact stack we planned (Panfrost + minigbm
  gbm_mesa + drm_hwcomposer). Its `Android.bp` files are a ready template; we still build Mesa from source for our
  Android version and keep the prebuilts only as a reference/quick test.

### Own Mesa build for Android, latest releases (2026-12-02) [C build, untested on hardware]
Recipe `re/newos/61..68_gpu_*.sh`; output `mods/gpu-android/mesa-26.3.1-panfrost-android37-arm64.tar.xz` (6.3 MB,
46 MB unpacked, SHA256SUMS) + the cross file; build tree WSL `~/build/h713/gpu-android` (4.1 GB, incl. NDK).
- Inputs: **Mesa 26.3.1** (sha256 4e4e438e… = release notes), **libdrm 2.4.134** (Mesa's wrap pins 2.4.133; we
  swapped in 2.4.134, sha256 ac5e74d1…, no published checksum file, wrapdb lists 2.4.134-1), **NDK r30**
  (30.0.16248370, SHA-1 5107f898… = Linux row of the download page), **Meson 1.12.1** (container's 1.3.2 is too old;
  Mesa needs >= 1.5). Host side in container `h713-build`: added `libclc-20-dev llvm-spirv-20 libllvmspirvlib-20-dev
  libclang-20-dev spirv-tools` (apt, as container root) for Mesa's host shader compilers (`mesa_clc`, panfrost precomp,
  in `gpu-android/host-tools`).
- Config: `-Dplatforms=android -Dplatform-sdk-version=37 -Dandroid-stub=true -Dgallium-drivers=panfrost
  -Dvulkan-drivers=panfrost -Dgles1/gles2/egl/gbm=enabled -Dllvm=disabled`, NDK clang API 37, `-mcpu=cortex-a53`.
- Checked: ELF note API 37 / NDK r30; links only NDK libs + libdrm (+ libhardware/libsync/libnativewindow/liblog,
  stubs at link time, real on device); no ARMv8.1+ instruction outside the `__aarch64_*` outline helpers (A53-safe);
  driver knows **Mali-G31** (`BIFROST_MODEL(PAN_PROD_ID(7,0,3))`); PanVK built for v6/v7 (Bifrost) and v10-v14.
  ICD header says Vulkan 1.4.363; the real level PanVK exposes on G31 is only known at runtime.
- Packaged with Android loader names: `lib64/egl/lib{EGL,GLESv2,GLESv1_CM}_mesa.so`, `lib64/hw/vulkan.mesa.so`,
  `libgallium_dri.so`, `libgbm_mesa.so`, `gbm/dri_gbm.so`, `libdrm.so`, `libexpat.so`, `etc/vulkan/icd.d/vulkan_mesa.json`
  (props as yukawa: `ro.hardware.egl=mesa`, `ro.hardware.vulkan=mesa`, minigbm `gbm_mesa`, drm_hwcomposer).
- Open: Vulkan file keeps soname `libvulkan_panfrost.so` (Mesa docs: Android's libvulkan wants it to match the file
  name -> `patchelf --set-soname vulkan.mesa.so`, or build in-tree); NDK build has no IMapper4 gralloc path (needs
  AOSP), so buffers go through minigbm. In the real Android tree Mesa is built in-tree; this build is the reference
  and the quick test.

### Stock Mali r20p0 vs our Mesa 26.3.1 Panfrost on the G31 (2026-12-02) [C files/source, S benchmarks]
Scripts `re/newos/70_stock_gpu.sh`, `71_gpu_compare.sh`; stock extension lists in `re/newos/gpu-compare/`.
- **Stock** (`vendor/lib/egl/libGLES_mali.so`, 32-bit only, 12.8 MB): OpenGL ES **3.2** + AEP (feature xml
  `android.hardware.opengles.aep`), GLES-CM 1.1, 129 GL + 33 EGL extension names. **No Vulkan driver on the device**
  (no `vulkan.*.so` in vendor; only the system loader), no OpenCL library, no `ro.hwui.use_vulkan`.
  Has geometry + tessellation shaders, `GL_EXT_protected_textures` / `EGL_EXT_protected_content` (secure video),
  `GL_EXT_YUV_target`, `GL_OVR_multiview_multisampled_render_to_texture`, `GL_ARM_*` (framebuffer fetch, program binary).
- **Mesa Panfrost on G31 (Bifrost v7)**: 64-bit; GLSL ES level 320 for arch >= 6 but **no geometry or tessellation
  shaders** (features.txt GLES3.2 list omits panfrost) -> effectively **ES 3.1 + most 3.2 extras** (blend advanced
  coherent, ASTC LDR+HDR, ASTC decode mode (v7+), framebuffer fetch, pixel local storage, robustness, MSRTT, texture
  buffer, sample shading, primitive bounding box). No protected content, no `EXT_YUV_target`, no OVR multiview in GLES.
- **Vulkan (PanVK)**: built, but `panvk_physical_device.c` refuses arch 6/7 unless
  `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1` ("not well-tested"); v7 would report 1.3; non-conformant (only v10 is).
  -> On our G31 plan for **GLES only** (`ro.hwui.use_vulkan=false`, SurfaceFlinger/HWUI on GLES), same as stock today.
- **Performance evidence [S, dated, weak]**: no current like-for-like G31 test. Manjaro forum thread (2021):
  G52 glmark2-es2-wayland blob r16p0 1119 vs Panfrost (Mesa 21.1) ~800-860; later post G31 (S905X2) Panfrost 344.
  Panfrost's Bifrost compiler has improved a lot since 2021. Verdict: expect Panfrost **at or somewhat below** the blob
  in heavy 3D, similar for UI; gains for us come from 64-bit, the newer kernel (GPU DVFS/thermal, stock is fixed
  700 MHz) and newer Android, not from the driver itself. Measure: glmark2-es2 on stock vs first mainline boot.

### Closed Mali driver on Linux 6.18 + Android 17: feasibility (2026-12-02) [C our notes, S search, I estimates]
- **Our r20p0 blob is 32-bit only.** A 64-bit Android 17 runs SurfaceFlinger/HWUI/apps as 64-bit processes, which
  cannot load it -> unusable there. Only a 32-bit-only Android 17 build could use it (not what raspberry-vanilla
  builds; whether AOSP 17 still supports a 32-bit-only target is unverified) and would drop the 64-bit gain.
- **64-bit G31 Android blobs found publicly:** only yukawa **r16p0** (2024-12 package, deleted 2026-12-02, re-download
  with `re/newos/52_yukawa_dl.sh`): older than ours, built for Amlogic's gralloc1 handle ABI. Rockchip's G31
  (RK3326/PX30) blobs up to g24p0/g29p1 are **Linux only** (GBM/Wayland/X11); no public Android 12+ RK3326 blob
  found [S, armbian/libmali-rockchip, rockchip wiki].
- **Pieces a closed-driver Android 17 needs:** (1) a 64-bit Android blob; (2) kbase on 6.18 that speaks the blob's
  UK version: forward-port our r38p2 (runs the r20p0 blob on 5.4 today) or re-add the old JIT ioctls to a current
  kbase; GPL, doable; (3) a gralloc that makes buffers in exactly the handle layout the blob checks, on DMA-BUF heaps
  (ION is gone since 5.11); (4) shims for Android 11/12-era vendor libs (libc++ etc.) on Android 17 (VNDK removed);
  (5) the blob's userspace security bugs stay unfixable.
- Estimate [I]: r20p0 on 64-bit Android 17 ~0 %; r16p0 64-bit route maybe 30-40 % and ~8-14 weeks, no Vulkan
  gain confirmed. Recommendation: Panfrost first (needed for the first boot anyway, works without any of the above),
  closed route only if measurements show a real gap.

### 64-bit Mali-G31 blob found: Allwinner H616/H618 Android 12 (2026-12-02) [C files, S research]
Search (two research agents + GitHub API, scripts `re/newos/72..78_h618_*.sh`, `lp_extract.py` = minimal LP/super
reader since lpunpack is gone; `device-audit/awimg_list.py` now auto-detects the entry layout).
- **Source:** well83 "T95 H616 clean Android 12 TV" (GitHub release t95-h616-u6, 2026-11-28,
  `T95-H616-a12-u6-user.img.xz`, 690,676,548 B, sha256 d432c200…, no published checksum; xz test OK), built from
  the Orange Pi H618 Android 12 SDK (Allwinner "apollo", first_api 31). Kept unpacked in WSL `~/fwdl/h618-t95/tree`
  (vendor + vendor_dlkm, 155 MB) next to the .xz; intermediates deleted.
- **Userspace 64-bit:** abilist `arm64-v8a,armeabi-v7a,armeabi`; `vendor/lib64/egl/libGLES_mali.so` (aarch64,
  18.1 MB) **r20p0-01rel0** (build f8adc226…, ours is 3e436789…): OpenGL ES 3.2 + CM 1.1, same DDK and UK 11.17 as
  our stock blob. 32-bit twin in `vendor/lib/egl`. Kernel module `vendor_dlkm/lib/modules/mali_kbase.ko`
  r20p0-01rel0 (UK 11.17), vermagic **5.4.302 aarch64**.
- **Vulkan:** vendor declares `android.hardware.vulkan.version` 4198400 (= 1.1.0), level 0, compute 0; the HAL
  `lib/hw/vulkan.apollo.so` is byte-identical to the 32-bit GLES blob, so r20p0 carries Vulkan 1.1 inside the blob.
  No 64-bit `vulkan.apollo.so` shipped (a lib64 copy of the blob may work as one: untested).
- **Gralloc:** Allwinner `gralloc.apollo.so` (lib + lib64), same mali_gralloc code family as our `gralloc.ares.so`
  (`mali_gralloc_ion_*`, `private_handle_t`); uses **libion / `/dev/ion`** plus `/dev/sunxi_drm_heap`; HIDL allocator
  2.0 + composer 2.2 services. The 64-bit blob itself references `/dev/ion` (ours references `/dev/sunxi_drm_heap`).
- **Meaning for the closed route:** blob availability is solved (same r20p0, 64-bit, Allwinner, matching gralloc).
  Left: kbase speaking UK 11.17 on 6.18 (port our r38p2 or this r20p0); **ION on 6.18** (removed in 5.11: forward-port
  the staging ION module or teach gralloc/blob another path); Android 12 vendor libs on Android 17 (HIDL
  graphics.common@1.0, libc++ shims); blob bugs stay. Revised estimate [I]: 55-70 %, ~5-9 weeks.

### Newer 64-bit G31 blobs: Amlogic r44p0, Rockchip g15p0 (2026-12-02) [C files, S research]
Script `re/newos/79_newblobs.sh`; files in WSL `~/fwdl/g31-blobs` (single blobs from pinned GitHub commits).
- **Google TV / Amlogic TV dumps are all 32-bit userspace** (tadiphone cgit, verified by agent): Chromecast 4K
  `sabrina` (Android 14, 2025-10; kernel kbase **r47p0**, `GPU_TYPE=dvalin`, LineageOS too), Chromecast HD `boreal`,
  Google TV Streamer `kirkwood` (PowerVR, not Mali), Onn 4K (yoc/sna), Xiaomi jaws, ADT-3, Amlogic ohm/aster.
- **Amlogic r44p0** (`khadas/android_vendor_amlogic_common_gpu-lib` @2b21dbb2, `dvalin_ion/libGLES_mali_default_8a_64-
  {t,s}-r44p0.so`, 19.9 / 18.9 MB, Android 13 / 12): aarch64, `Bifrost-"r44p0-01eac0"`, names Mali-G31.
  Gralloc4 (HIDL mapper@4.0, AIDL allocator V1 on -t, `libgralloctypes`, `arm.graphics.ArmMetadataType`) and
  **`libdmabufheap` (DMA-BUF heaps), no `/dev/ion`**. Vulkan ICD entry present, no OpenCL. Also there: 64-bit r25p0
  (Android 11), 32-bit u-r44p1/u-r47p0.
- **Rockchip g15p0** (RK3326/PX30 G31, Android 14 SDK, `TinkerBoard-Android/rockchip-android-vendor-rockchip-common`
  @d7c0fc5c `gpu/MaliTDVx/lib/arm64/libGLES_mali.so`, 44.9 MB): aarch64 `Bifrost-"g15p0-01eac0"`, Mali-G31;
  gralloc4 mapper@4.0 + **AIDL allocator V2 + graphics.common V4**, `libdmabufheap`, no ION; **Vulkan + OpenCL**.
  Older: g7p0 (Android 12), g2p0 (Android 11). Same blob in LineageOS 21-23.2 Rockchip vendor trees.
- **Meaning:** both use the standard Arm gralloc4 metadata + DMA-BUF heaps (in mainline 6.18), so **no ION port**;
  pair with Arm's open-source gralloc (r44p1..r51p0) or Rockchip's Arm-based gralloc. Kernel: matching kbase
  (Arm r44p0 Bifrost kbase source; Rockchip g15p0..g29p1 in their 6.1 tree, g29p1 builds on >= 6.13). Open: the
  exact UK version each blob requests (not read yet), mapper@4.0 HIDL on Android 17 (AIDL/stable-C mapper is the new
  rule; support for HIDL mapper on a fresh Android 17 vendor unverified). Estimate [I] now ~65-80 %, ~4-7 weeks,
  Rockchip g15p0 first (newest Android target, Vulkan + OpenCL).

### Exhaustive 64-bit G31 search + kernel interface match (2026-12-02) [C disassembly/headers, S searches]
Scripts `re/newos/80..88_*`; blobs in WSL `~/fwdl/g31-blobs`. Four search agents (vendor repos, firmware images,
Google TV dumps, broad web) found **no 64-bit G31 Android blob newer than Rockchip g15p0**:
- Rockchip RK3326 "MaliTDVx" arm64: g15p0-01eac0 (Android 14, reused unchanged on every public Android 15/16 /
  LineageOS 21-23.2 tree), g7p0/g7p1 (Android 12/13), r21p0 (Android 11; the "g2p0" note earlier was wrong, that
  was MaliG52). No g18p0..g29p1 for 3326 anywhere.
- Amlogic dvalin 64-bit: r44p0 (Android 12/13), r25p0, r21p0, r20p0, r16p0. Newer (u-r44p1, u-r47p0) only 32-bit.
- Allwinner: H616/H618 r20p0 only (also in `YAJATapps/android_hardware_aw`).
- Firmware images: every Google TV / Android TV / TV-box dump with G31 is 32-bit userspace (also allwinner
  apollo_lybox H618, S905X4/Y4 SEI boxes, LineageOS G31 devices all `userspace: arm`). 64-bit images exist only for
  Khadas VIM3L (AOSP yukawa, r16p0/r21p0 era), ODROID-C4 Android 9, Radxa Zero preview; BayLibre/Khadas Android 16
  VIM3L moved to Mesa. Nothing 64-bit for H713.
- Newer Bifrost blobs exist only for **Mali-G52** (Rockchip g25p0, g29p1 "MaliG52_for_a53"): the g29p1 build's
  DDK check is built for `0x07000002` (arch 7.0, product major 2 = G52); ours reports product major 3 (G31) ->
  rejected. g15p0 is built for `0x70030000` (= tDVx/G31). Binary-patching the ID is a hack, not pursued.
- **Requested kernel interface (VERSION_CHECK {11, minor}, read from the code):** H616 r20p0 11.17 (calibration),
  Rockchip g15p0 **11.36**, Amlogic r44p0 **11.39**, G52 g29p1 11.46. A blob rejects a kernel whose minor is lower.
- **Open kbase sources:** Rockchip `rockchip-linux/kernel` develop-6.12 and develop-6.1 = g29p1-12eac0 **UK 11.46**;
  develop-6.6 and develop-5.10 = g25p0-00eac0 UK 11.47. LineageOS `android_kernel_amlogic_gpu-modules` bifrost
  r25p0 11.21, r32p1 11.31, r37p0/r38p1 11.35, r38p2 11.38, r42p0 11.37, r43p0 11.38, r44p0/p1 11.39, r47p0 11.42.
  **Our running r38p2 = UK 11.38** (device log) -> already >= 11.36 for g15p0.
- Plan for the closed route: Rockchip g15p0 blob + Rockchip develop-6.12 g29p1 kbase (11.46) ported 6.12 -> 6.18 with
  a generic devicetree/sunxi platform + Arm open gralloc4 on DMA-BUF heaps.

### Kernel version choice for Android 17 (2026-12-02) [C kernel.org / AOSP refs, I recommendation]
Scripts `re/newos/89_kver.sh`, `90_kver2.sh`.
- kernel.org now: mainline 7.4-rc5, stable **7.3.7**, longterm **6.18.66**, 6.12.120, 6.6, 6.1 (5.15/5.10 EOL).
- Android common kernel: Android 17's only GKI line is **android17-6.18** (6.18.39 at branch head; quarterly
  branches 2026-04..12; GKI branch deprecated 2027-10-01 per source.android.com). **android18-7.3** already exists
  (next Android). android16-6.12 is the previous line.
- Mainline H713 project (efc7719): Linux 6.18.38 + 376 patches; no 7.x work seen.
- Choice: **6.18 LTS** (matches Android 17 GKI + the H713 patch series; ACK-only features like incfs are optional for a
  non-certified build). Highest technically possible: 7.3 (Android 18's line) at the cost of rebasing 376 patches over
  5 releases + kbase port; worth it only when moving to Android 18.

### Closed-driver route step 1: Mali kbase r47p0 builds for our Linux 6.18 (2026-12-02) [C build, untested on HW]
- **Source choice:** Rockchip `rockchip-linux/kernel` develop-6.12 g29p1 (UK 11.46) was tried first
  (`re/newos/91..94`, `~/build/h713/kbase-g29p1`) but Rockchip code (OPP select, pvtm, wakelocks) is woven into the
  core. Switched to **Arm r47p0 from the Google Nest mirror** (UK **11.42**, enough for g15p0 11.36 and r44p0 11.39;
  `re/newos/95_nest_r47.sh`, tarball sha256 b858d8d3…); its only Amlogic touches in the core are two fault counters
  and one widened DVFS guard. Its `platform/devicetree` is Amlogic code, so we use Arm's plain generic platform files
  from the Rockchip tree (config_devicetree, runtime_pm, clk_rate_trace).
- **Build:** `mods/kernel/mali/build-r47p0-mainline.sh` (container, `LLVM=1`, out-of-tree against
  `~/build/h713/mainline/build/linux-6.18.38-*`), platform **`h713`** = overlay
  `mods/kernel/mali/overlay-r47p0-mainline/` + patches `mods/kernel/mali/patches-r47p0-mainline/`
  (generated by `re/newos/97_mkpatch.sh` from `re/newos/edits/000N.sh`):
  - 0001 kbuild: `$(src)` is relative for external modules on Linux >= 6.10 -> use `$(KBUILD_EXTMOD)`.
  - 0002 6.18 API: `timer_delete(_sync)`, `hrtimer_setup(_on_stack)`, `shrinker_alloc/register/free` (2 shrinkers),
    no `fence_value_str`, `FOP_UNSIGNED_OFFSET`, void platform `remove`, void `dma_set_max_seg_size`, driver page
    migration compiled out (no longer open to drivers in 6.16+; `CONFIG_PAGE_MIGRATION_SUPPORT` off), DVFS hook only
    with Arm DVFS. Version gates verified on 6.18 only.
  - 0003 kbuild: Linux ignores `EXTRA_CFLAGS`; pass the Makefile's `-DCONFIG_MALI_*` via `ccflags-y`.
  - `platform/h713/mali_kbase_h713.c`: deasserts the DT `resets`, takes the **`bus` clock out of kbase's list**
    (kbase devfreq sets every listed clock to the GPU OPP rate with a plain operating-points-v2 table; the H713 node is
    Panfrost-style `core`+`bus`), keeps it on itself; defines the two Amlogic fault counters as read-only params.
- **Result:** `mods/kernel/mali/out-r47p0-mainline/mali_kbase.ko` (846,640 B, sha256 f73767a8…), vermagic
  `6.18.38 SMP mod_unload aarch64`, `r47p0-01eac0 (UK version 11.42)`, all 271 undefined symbols exported by our
  kernel, no modpost warnings; 292 compiler warnings = MIN/MAX redefinition + Amlogic `#if CONFIG_MALI_LOW_MEM`
  (harmless).
- **DT match (HY450 DTB):** `arm,mali-bifrost` ✓, irq names job/mmu/gpu (kbase accepts lower case) ✓, `mali-supply`
  ✓, resets ✓ (our hook), power-domains ✓ (runtime PM), `operating-points-v2` ✓.
- **CVE check (2026-12-02, `re/newos/106..111`):** the 6 diffs shipped with r47p0 (`src/cve_patches`) are **all
  already in the tree** (content match per hunk, `107_hunkscan.py` / `108_hunkmatch.py`; 2937 checked by hand,
  restructured but equivalent). **Later CVEs that include Bifrost r47p0** (NVD CNA ranges, research agent, Arm pages
  not readable): CVE-2024-6790 (hang), CVE-2025-0427, -0819, -3212 (UAF), CVE-2026-0001, -12285, -12387, -7477 (UAF),
  -9040 (race; Bifrost r54p2 is still *affected*, fix release not named). None in CISA KEV. Not applicable: 2024-4610
  (r34-r40), 2025-0072 and other Valhall/CSF-only, 2026-7476 (r49p3+), userspace-only 2025-1246/2026-9034.
  Arm publishes only full releases, no diffs. Newest public Bifrost kbase sources: Nest + LineageOS stop at r47p0;
  **Rockchip g29p1** (develop-6.12 upgraded 2026-04-10, develop-6.1 2026-07-01, plus Rockchip UAF fixes 2025-06/10).
  Rockchip code in the g29p1 core is ~16 lines (3 `soc/rockchip` headers, wakelock, OPP/regulator handling in devfreq).
  Which of the 2025/2026 CVEs g29p1 fixes is unknown ("g" releases are not named in the CVE ranges).
- **Open:** (1) choose: r47p0 + accept/backport, or rebase on Rockchip g29p1 (newest public). (2) Panfrost (`CONFIG_DRM_PANFROST=m`) binds the same node: blacklist it when kbase
  is used. (3) Bus clock stays on at runtime-idle (small idle cost). (4) Nothing loaded on hardware yet.

### Closed-driver route step 2: kbase g29p1 (Rockchip) builds for 6.18; comparison with r47p0 (2026-12-02) [C]
- **Port:** `mods/kernel/mali/build-g29p1-mainline.sh`, overlay `overlay-g29p1-mainline/` (platform `h713` as for
  r47p0, plus stand-in headers `include/soc/rockchip/{rockchip_opp_select,rockchip_system_monitor,rockchip_ipa}.h`:
  OPP-info flags + DVFS mutex, system monitor registration returns -ENODEV which the core already handles),
  one patch `patches-g29p1-mainline/0001` (EXTRA_CFLAGS via ccflags-y, timer_delete, hrtimer_setup(_on_stack),
  driver page migration off, fence_value_str gone; g29p1 already handles shrinker_alloc/FOP flags/void remove).
  `CONFIG_ARCH_ROCKCHIP` blocks stay off. Output `mods/kernel/mali/out-g29p1-mainline/bifrost_kbase.ko` (884,088 B,
  sha256 46867aae…), `g29p1-12eac0 (UK version 11.46)`, vermagic 6.18.38, 281 undefined symbols all exported, no
  modpost warning, 1 compiler warning; only Rockchip-named symbols left are our local stubs.
- **Comparison r47p0 (Nest) vs g29p1 (Rockchip develop-6.12)** (`re/newos/112..114`):
  - Age: r47p0 ~early 2024; g29p1 ≈ Arm r54 era (Rockchip calls g22 "r47"), imported 2026-04 / 2026-07.
  - Interface UK 11.42 vs 11.46: 11.43/11.44 make IMPORT_SYNC/KERNEL_SYNC and SAME_VA memory flags queryable; 11.45
    re-allows a child process to use an inherited /dev/mali fd; 11.46 drops JM incremental rendering (`renderpass_id`
    -> padding, same atom size 64 B; kernel ignores the old START/END_RENDERPASS bits) -> older blobs (g15p0 11.36,
    r44p0 11.39) still load, the IR fallback for tiler-OOM scenes is gone (test item).
  - Security: r47p0 has the 6 shipped 2024 fixes; g29p1 additionally contains Rockchip's kctx kobj UAF (2025-06) and
    kctx_list UAF (2025-10) fixes and, by era, most likely Arm's 2025 fixes (CVE-2024-6790, 2025-0427/0819/3212) [I];
    the 2026 CVEs list r54p1-r54p2 as affected, so probably still open in both [I].
  - Code: +6192/-4544 lines in 158 JM-core files; biggest changes in mmu (1299), core_linux (1236), new MMU fault
    decoder (readable fault reasons), job scheduler js.c (534), hw issue table (437, newer errata), mem (351),
    devfreq (253). New sysfs: `utilisation`, `utilisation_period`, `total_gpu_mem`, `private_gpu_mem`.
  - Kernel support: version gates up to 6.13 (r47p0: 6.6) -> 1 port patch vs 3, kernel 6.12 tested by Rockchip.
  - Devfreq: g29p1 uses `dev_pm_opp_set_rate` (OPP core drives the first clock only); r47p0 sets every listed clock
    itself (needed our bus-clock workaround). Module name `bifrost_kbase.ko` vs `mali_kbase.ko`.
  - Lost vs r47p0: nothing for our G31 found; Amlogic fault counters / meson extras not present (not needed).

### Closed-driver route step 3: gralloc for Android 17 (research + source fit, 2026-12-02) [C source, S AOSP]
Scripts `re/newos/119..122`; sources in WSL `~/build/h713/gralloc/{rk-lineage,rk-a14,aml,arm-r41p0}`.
- **What g15p0 needs** (imports): HIDL `IMapper 4.0::getService` + `android::gralloc4::decode*` (standard metadata) +
  `arm.graphics.ArmMetadataType`, AIDL `IAllocator` descriptor, AHardwareBuffer/ANativeWindow, `libdmabufheap` for its
  own allocations. No private-handle strings found, but it does call `AHardwareBuffer_getNativeHandle` -> keep the
  Rockchip handle layout to be safe.
- **Android 17 rules** (agent, AOSP main + android17-release read 2026-12-02): FCM 202404/202504/202604 require the
  stable-C **mapper 5** and allow AIDL allocator V1-V2, no HIDL mapper; FCM 8 (Android 14) still allows HIDL mapper 4.0.
  libui in Android 17 still has Gralloc2/3/4/5 clients (tries 5 first); mapper@4.0 + libhidlbase still built. So:
  mapper-4-only works only with vendor `target-level` 8 (non-certified OK, ages out). Chosen direction: **mapper 5 for
  the system + an in-process mapper@4.0 adapter for the closed blob** (no HIDL service, target level 202604). Gain is
  mainly future-proofing; RAM saving estimated 2-5 MB [I], negligible frame-time effect (mapper is not per-frame).
- **Sources:** (1) Rockchip gralloc shipped with g15p0: `TinkerBoard-Android/rockchip-android-hardware-libgralloc-bifrost`
  @android14-rockchip (2024-04-28), LineageOS port `gugugaga-rockchip/android_hardware_rockchip_libgralloc_bifrost`
  @lineage-23.2 (2026-09-23, Android 16 Soong, graphics common V7) = **base**; Apache-2.0 headers; AIDL allocator V1 +
  HIDL mapper 4 only; Rockchip core ≈ Arm **r41p0** (4.x mapper differs by 54 lines from Arm r41p0). (2) Arm's
  **stable-C mapper + allocator V2** exist publicly only in Amlogic's Arm-gralloc fork
  `codewalkerster/platform_hardware_amlogic_gralloc` @openlinux/ott/u-amlogic (2025-12-02): `src/stablec/mapper`
  (~600 lines, Amlogic bits behind `GRALLOC_AML_EXTEND`), built on Arm's newer `idl_common/mapper/mapper_common.*`
  (import_buffer/free_buffer/... API-neutral layer that the r41p0-based Rockchip tree lacks), allocator V2 =
  `allocate2`/`isSupported`/`getIMapperLibrarySuffix` (~110 lines). (3) Arm r41p0 full source public at
  gitlab.arm.com/arm-reference-solutions/gralloc (newer branches there are stubs); developer.arm.com tarballs unverified.
  Amlogic handle has extra fields -> keep Rockchip's `private_handle_t`.
- **Work plan:** port Arm `mapper_common` + `mapper_types` onto the Rockchip core, add `stablec/mapper` (Aml parts off),
  add allocator V2 methods, build a vendor `android.hardware.graphics.mapper@4.0` adapter whose `getService` returns an
  in-process mapper for the blob. All of it needs the Android 17 source tree to compile (not synced yet).

### Build host for Android 17: Google Colab via the official Colab CLI (2026-12-02) [C]
- Local PC can't hold source + build (C: had 98 GB; AOSP shallow ~80-100 GB + out 150-200 GB). User has Google AI
  Pro with **Colab Pro** (599 compute units at setup).
- **Colab CLI** (Google, PyPI `google-colab-cli` 0.8.0, Apache-2.0, Linux/macOS) installed in WSL venv
  `~/tools/colab-cli-venv`, linked as `~/.local/bin/colab` (`re/newos/129..132`). OAuth login done by the user
  (scopes: profile/email, colaboratory, cloud-platform, drive.file); token kept by `keyrings.alt` PlaintextKeyring in
  `~/.local/share/python_keyring/keyring_pass.cfg` (0600; WSL has no OS keyring). Revoke: `colab logout`.
- **Measured runtimes:** standard CPU = 2 threads / 12.7 GB / 226 GB; **high-RAM CPU (`colab new --high-mem`) =
  8 threads (4 cores, AMD EPYC 7B12) / 50 GB / 226 GB disk, Ubuntu 24.04, ≈ 0.26 units/h**. TPU v6e-1 request
  waited > 8 min without allocation (no capacity), cancelled; v5e-1 untested. The CLI can stop only sessions it
  created; browser sessions are stopped in Colab's "Sessies beheren".
- Fit: RAM fine, disk tight (shallow sync + only needed images), 8 threads -> first full build several hours [I].
  Sessions are ephemeral: keep the synced source / outputs on Drive (`colab drivemount`).

### Local Android 17 tree (started 2026-12-02) [C]
- C: freed by the user to 466 GB, so the build runs locally in WSL (faster first build, incremental rebuilds; Colab
  stays as backup). Host: i9-11900H 8C/16T, WSL 24 GB RAM + 48 GB swap (`.wslconfig`; raised from 16 GB after the 2026-12-02 OOM), NVMe.
- Packages (`re/newos/134_aosp_deps.sh`, as root): AOSP Ubuntu list + git-lfs + raspberry-vanilla extras (dosfstools,
  e2fsprogs, fdisk, kpartx, mtools, rsync) + bc/cpio/lz4/libssl-dev. `repo` 2.71 in `~/bin` (`135`), generic git
  identity "hy450 builder <builder@localhost>".
- Tree `~/aosp17` (`136`): `repo init -u https://android.googlesource.com/platform/manifest -b android-17.0.0_r1
  --depth=1` + raspberry-vanilla `android-17.0` local manifests `manifest_brcm_rpi.xml` and `remove_projects.xml`
  (25 projects removed). Sync (`137`): `repo sync -c -j8 --no-tags --no-clone-bundle --optimized-fetch --force-sync`,
  log `~/aosp17/sync.log`, started 14:36.
- Next: baseline `lunch aosp_rpi5_tv-cp2a-userdebug` build to prove the toolchain (`make bootimage systemimage
  vendorimage -j10`), then fork the TV product into `device/magcubic/hy450` (our 6.18 kernel/DTB, Mesa Panfrost
  first, gralloc/minigbm, drm_hwcomposer).

## First HY450 test build (2026-12-02) [C]
- Build setup: rootless podman installed in WSL (via `wsl -u root`), container `h713-build` per the project's
  docs/build-container.md (Ubuntu 24.04 + LLVM 20.1.8); working clone `~/build/h713` (project efc7719) with
  submodules U-Boot 65d41a8, TF-A 287dca2, sunxi-tools 269dfa2 (crust not needed). Our additions in the clone:
  `boards/hy450/`, kernel patch `0900-arm64-dts-h713-add-the-hy450-board-dts.patch` (last in the series),
  U-Boot `configs/hy450_defconfig` and fragment `configs/fragments/h713_hy450test.config`, hy450 entries in
  `mainline/build/uboot-prove-fragments.sh`. `boards/check.sh`: green.
- Outputs in `mods/mainline-hy450/out/` (SHA256SUMS, BUILD.txt): `bl31.bin` (53 KB), U-Boot
  `u-boot-sunxi-with-spl-hy450test.bin` (hy450 base + role hy450test = host + **environment in RAM only, no
  saveenv, no power gate**; config checked: para1 0x1104, para2 0x08000000, 792 MHz), `h713-kernel.fit` (7.6 MB,
  Linux 6.18.38 + 376 patches, conf-sun50i-h713-hy450), `sun50i-h713-hy450.dtb`, `sunxi-fel` (trap-door build).
  51 modules in the clone's `mainline/build/modroot.*`. No rootfs yet. **Nothing has run on hardware.**
- Disk cleanup the same day (user-approved): other-model firmware downloads in `~/fwdl` (~55 GB), superseded OTA
  builds v0..v2 + applied trees (~13 GB), the unpacked `vendor-fw/hy450-androidpctv` (3.5 GB; the .rar stays).

Helper scripts: `re/newos/01_facts.sh` .. `05_fel_dram.sh`.

## Android device tree, Android kernel config, Panfrost Mesa in Soong (night of 2026-12-02) [C build-level, nothing booted]
- **Kernel config for Android:** our 6.18 HY450 config was Debian-minimal (no binder, SELinux, eBPF, PSI, memcg,
  FUSE, dm-verity, DMA-BUF heaps). AOSP 17's `kernel/configs/c/android-6.18/*.config` are **empty placeholders**,
  so the fragment uses the newest filled set, `b/android-6.12/android-tv-base.config` (Android 16), plus arm64
  hardening (PAN, KASLR, kCFI, SCS; **no COMPAT**: 64-bit only) and low-RAM extras (PSI, memcg, cpusets, lz4 zram,
  MGLRU, userfaultfd, DMA-BUF heaps, EROFS). Generator + dry run: `re/newos/149_android_kcfg.sh` (merge +
  olddefconfig against the real tree; **0 options lost**). 6.18 renames/moves: `CFI_CLANG` -> `CFI`; iptables need
  `NETFILTER_XTABLES_LEGACY` + `IP(6)_NF_IPTABLES_LEGACY`; `SW_SYNC` needs debugfs (left out). 11 options exist
  only in the Android Common Kernel (ASHMEM, QUOTA2, UID_SYS_STATS, CPU_FREQ_TIMES, ...): not available on mainline.
  Fragment installed as `mainline/patches/kernel/board/android.config`; build `re/newos/151_build_android_kernel.sh`
  (`KERNEL_CONFIG=android`, outputs `Image-android.gz`, the Debian kernel stays as it was).
- **16 KB pages:** the Pi 5 template sets `TARGET_BOOTS_16K`. Our product doesn't: the Cortex-A53 has no 16 KB
  granule (TRM: ID_AA64MMFR0_EL1.TGran16 = 0, "not supported"; confirmed on linux-arm-kernel 2016, https://lists.infradead.org/pipermail/linux-arm-kernel/2016-January/398520.html) [S], our kernel is 4 KB, and 4 KB wastes less of 2 GB.
- **Display path for Android [C source]:** mainline H713 scans out through the tiny KMS driver
  `sun50i-h713-afbd` (GEM DMA/CMA, XRGB/ARGB + NV12/NV16, adopts the panel the MIPS firmware brought up).
  Mesa's pipe loader falls back to **kmsro** for any unknown KMS driver name, and kmsro pairs it with the Panfrost
  render node, so no Mesa patch is needed (`pipe_loader_drm.c`).
- **Panfrost Mesa as Soong modules:** raspberry-vanilla's `external/mesa3d-rpi` is a ninja-to-soong conversion for
  v3d/vc4 only. We built ninja-to-soong in the h713-build container (Ubuntu cargo 1.75; Cargo.lock v4 removed),
  NDK r30, Meson 1.12.1, host `mesa_clc` + panfrost precomp, and generated Mesa 26.3.1 with Panfrost GLES + PanVK
  + GBM: 5,081-line Android.bp, first try (`mods/android-hy450/n2s/`, `re/newos/153`/`154`). Because the allocator
  links `libgbm_mesa` by name and duplicate module names are an error, the plan is **one combined Mesa**: regenerate
  `external/mesa3d-rpi` with `vc4,v3d,panfrost` + `broadcom,panfrost` and the same module names (`re/newos/159`).
- **Product `aosp_hy450_tv`** (`mods/android-hy450/device/magcubic/hy450`): fork of aosp_rpi5_tv with
  `atv_lowram_defaults`, 64-bit only, cortex-a53, no camera/CEC/ethernet/touch/virtualization/Broadcom Vulkan,
  GLES via Mesa Panfrost (`ro.hwui.use_vulkan=false`), minigbm gbm_mesa + drm_hwcomposer, PSI lmkd, zram 50 % lz4,
  heapgrowthlimit 128m. Reuses the template's generic HALs via a Soong namespace import of `device/brcm/rpi5`.
  Boot image v2 with the DTB inside; system/vendor/metadata/userdata on a **USB stick** by GPT name
  (`androidboot.boot_devices` = the three H713 USB controllers 4101000/4200000/4300000) so the eMMC is never written.
  Open: audio card names, Wi-Fi modules (aic8800 stage), HDMI-in, keystone, IR keymap, sepolicy.
- **Build fixes (2026-12-02):** `BOARD_WLAN_DEVICE` must be one of the wifi HAL's known names (the HAL rejects
  `aic8800`; `bcmdhd` stays, the AIC8800 is driven through plain nl80211). Panfrost's `pan_context.c` and
  `panthor_kmod.c` include `util/libsync.h` -> `android/sync.h`, so every `libpan*` static library needs `libsync`
  (added in `mesa3d_hy450.rs`, the combined Mesa regenerated).
- **USB-stick image (2026-12-02, tested on synthetic input):** `re/newos/163_make_usb_image.sh` builds
  `~/build/h713/hy450-usb.img` as a **file** (it never writes a disk). Our U-Boot has USB storage, ext4 and
  `distro_bootcmd` but no Android boot-image support, so partition 1 `hy450_boot` is ext4 with
  `extlinux/extlinux.conf` + Image + DTB + ramdisk unpacked from boot.img (same cmdline), marked legacy-bootable;
  then `hy450_system`, `hy450_vendor` (raw ext4 from the build), `hy450_metadata` and `hy450_userdata` (empty
  ext4). The script checks every ext4 superblock. Tested with the Pi baseline system/vendor and a mkbootimg v2
  boot.img from our staged kernel: layout, flag and extlinux.conf read back correctly. Boot path on hardware:
  FEL-load our U-Boot, `distro_bootcmd` finds the stick. Writing the stick (dd) stays a user step.
- **Clocks for the first Android boot (decided 2026-12-02):** the product boots with the mainline tables as they
  are: CPU up to 1296 MHz at 1.06 V, GPU 600 MHz (PLL_GPU fixed at 600 MHz, DVFS by the GPU's own divider, so no
  PLL relock). Our unit's stock points (CPU 1416 @1.06 V / 1512 @1.10 V, GPU 700 MHz with pll-gpu at 696 MHz,
  hardware.md) differ from the HY310 the series was tuned on, where 1416 MHz corrupted memory. Restoring them
  changes the GPU PLL too, so it stays a separate step after a stable first boot, with a 45-minute soak per point.
- **Wi-Fi for Android:** AIC8800 bsp/fdrv/btlpm built against the Android kernel; firmware path is the module
  parameter `aic_fw_path` set in `modules.options` (`BOARD_VENDOR_KERNEL_MODULES_OPTIONS_FILE`) to
  `/vendor/etc/firmware/aic8800D80`; the `_h_` SDIO firmware comes from the pinned radxa tarball (the 2026
  driver needs it, patches/aic8800/README.md). Loaded with `exec_background` at post-fs. Bluetooth (UART HCI
  through btlpm) is not wired into the Android BT HAL yet.
- **Bluetooth for Android (2026-12-02, built offline, untested on hardware):** the stock remote is a **BLE
  remote** (1d5a:c081), so Bluetooth matters (IR is a fallback: `rc-h713-fd02` covers the fd02/ff00 NEC
  remotes with standard KEY_ codes, which Android's Generic.kl maps). The AIC8800 BT is H4 on UART1
  (1.5 MBd, RTS/CTS) and the Debian image attaches it with `hciattach` after a raw HCI_Reset (upstream doc 156:
  hci_uart never resets, and after a warm reboot the first command can be lost). Android has no hciattach, so
  `device/magcubic/hy450/btattach/hy450_btattach.c` (ours, Apache-2.0) does the same: finds the ttyS on
  `2500400.serial`, raw 1.5 MBd, HCI_Reset every 100 ms (max 80) until Command Complete, then `TIOCSETD N_HCI`
  + `HCIUARTSETPROTO H4`, holds the port, resets again on exit. Tested against a fake controller on a pty
  (answered on try 3). init: `hy450_wifi_load` (modprobe aic8800_fdrv) -> `vendor.hy450.wifi_loaded=1` ->
  modprobe hci_uart -> service `hy450_btattach` (user bluetooth, CAP_NET_ADMIN). The Pi BT HAL then uses hci0
  through the HCI user channel. **First-boot check:** UART1 has no `serial1` alias, so its tty is ttyS1 only by
  probe order (ueventd gives `/dev/ttyS1` to bluetooth).

### Sepolicy notes from the first full build (2026-12-02) [C]
- The device `file_contexts` must not repeat a path spec that `device/brcm/rpi5/sepolicy` or core sepolicy already has: the build stops with "Multiple same specifications" (it did for `/dev/dri`, 91 min in). Our file is now comment-only.
- The inherited rpi5 policy labels `/dev/block/mmcblk0p1/3/5/6/7` as boot/userdata/system/metadata and `/dev/block/sda1/3/5/6/7` the same way. On the HY450 `mmcblk0` is the **eMMC** (vendor partitions), and our USB stick uses `sda1..5` (`hy450_boot, system, vendor, metadata, userdata`). Labels only matter when enforcing, so the first permissive boots are fine; before going enforcing, stop importing rpi5's `file_contexts` (or copy the rest of its policy without it) and label `/dev/block/by-name/hy450_*` targets ourselves.

### First aosp_hy450_tv build: done (2026-12-02 23:53) [C build, not booted]
Four tries; the three failures and fixes: duplicate `/dev/dri` file context (removed ours), duplicate `ro.hwui.use_vulkan` (now `TARGET_USES_VULKAN := false`), init service without `user` (host_init_verifier; `user root`). Output: boot.img v2 22 MB (cmdline: ttyS0 console, permissive, `boot_devices` = all six H713 USB host controllers), system.img 2.5 GiB, vendor.img 384 MiB, arm64 only.

Checked in the output and in source (no device needed):
- vendor: 57 modules, `modules.load` (afbd, panfrost, aic8800_bsp, aic8800_fdrv), `modules.options` (`aic_fw_path`), 15 firmware files, `hy450_btattach`.
- Graphics: Mesa EGL apex `libgallium_dri.so` contains Panfrost. EGL on Android opens the Panfrost render node; GBM uses kmsro as fallback for our KMS driver (DRM name `sun50i-h713-afbd`, not in Mesa's list, which is fine); minigbm `gbm_mesa` treats panfrost as a GPU with a separate display controller and finds `/dev/dri/card*`; drm_hwcomposer scans `card*` too. No device properties needed.
- Kernel: USB EHCI/OHCI, usb-storage, SCSI disk and ext4 are built in, so first-stage init can mount `hy450_system`/`hy450_vendor` from the stick without modules.
- USB-stick image: `re/newos/163_make_usb_image.sh` -> `~/build/h713/hy450-usb.img` (6 GiB sparse, 5 ext4 partitions verified).

Open for the first boot: whether U-Boot's distro_bootcmd picks the stick (USB is scanned after mmc; the stock eMMC has no extlinux, so it should fall through), ttyS1 = UART1 for BT, SELinux labels (rpi5 ones are wrong for us, permissive for now), audio card names, HDMI-in, keystone.

### First-boot command: FEL + boot script, eMMC never scanned (2026-12-03) [C config, not run]
Our U-Boot boots `fel mmc_auto usb0 pxe dhcp` in that order. Plain `distro_bootcmd` would probe the stock eMMC
(`mmc_auto`) before the stick, and both U-Boot builds have `CONFIG_EFI_VARIABLE_FILE_STORE=y` (UEFI variables are
saved to `ubootefi.var` on a FAT partition; the stock eMMC has FAT partitions). The test build's own environment is
RAM-only. To make the first boots provably eMMC-free, `re/newos/165_fel_usb_bootscript.sh` builds a U-Boot script
(`~/build/h713/hy450-usb.scr`). U-Boot's `fel` entry runs it first. It boots `extlinux.conf` from the first USB
disk that has one and powers off otherwise, so `mmc_auto` is never reached. User command (projector in FEL mode):

    sunxi-fel -v -p uboot u-boot-sunxi-with-spl-hy450test.bin write 0x43100000 hy450-usb.scr

The kernel (21 MB at 0x40080000) ends well below 0x43100000. Later idea: build the test U-Boot without
`EFI_VARIABLE_FILE_STORE` (or with `boot_targets` = `fel usb0`) so even a script-less FEL boot can't touch the eMMC.

### Closed Mali driver for Android 17: built (2026-12-03) [C build + static checks, not run on hardware]
Second product **`aosp_hy450_tv_mali`** (device `hy450m`: the same board, its own `out/` directory; `HY450_GPU := mali`
switches the graphics block of `device.mk`). The Panfrost product is unchanged apart from blocklisting the closed driver.

| Piece | What | Where |
|---|---|---|
| Kernel | Arm kbase **g29p1** (Rockchip develop-6.12, UK 11.46), built against the Android kernel tree | `mods/kernel/mali/out-g29p1-android/bifrost_kbase.ko` (sha256 920bad15…) |
| GLES / Vulkan / OpenCL | Rockchip RK3326 **g15p0** `libGLES_mali.so` (Android 14, arm64, UK 11.36) | local only: `~/build/h713/mali-vendor` (re/newos/166) |
| Gralloc | **Arm reference gralloc r54p3 for Mali-G31** (`BX304EG31-SW-99005-r54p3-02eac0`, Apache-2.0): AIDL allocator V2 service + stable-C mapper 5 | `vendor/arm/wsialloc` (re/newos/167) |
| Mapper 4 for the blob | our `libhy450_mapper4` + Arm's HIDL mapper code compiled into `mapper.arm.so` | `mods/android-hy450/device/magcubic/hy450/mali/` |

**Why the adapter.** The blob allocates through AHardwareBuffer / DMA-BUF heaps (system mapper 5) but reads buffer
metadata only through HIDL `IMapper 4.0`, obtained with `IMapper::getService()`. Android 17 has no hwservicemanager
(the `system/bin` symlink points at a binary that is not installed) and FCM 202604 requires mapper 5 and no HIDL mapper
in the manifest, so `getService()` would return null. `re/newos/166_mali_blob_prep.py` renames the blob's NEEDED
`android.hardware.graphics.mapper@4.0.so` to `libhy450_mapper4.so` (37 bytes in `.dynstr`; checks that the name is a
single whole NEEDED string). The adapter links the real mapper@4.0 library and only defines `IMapper::getService()`,
which loads `HIDL_FETCH_IMapper` from `/vendor/lib64/hw/mapper.arm.so` in-process.

**Why one mapper library.** Arm's gralloc keeps the imported-buffer table per library and refuses mutable metadata
(crop, dataspace, ...) of buffers that library did not import. libui imports through mapper 5, so the blob's mapper 4
calls must hit the same table: `re/newos/167` builds `mapper.arm` from Arm's stable-C mapper **plus** Arm's HIDL mapper
source (Arm's own module is kept as `mapper.arm.upstream`, not installed).

**Build fixes on the way:** Soong refuses two versions of one AIDL interface anywhere in a module's dependency graph
(`required` counts too): the blob wants graphics.common V4, libgralloctypes/allocator V2 use V7 -> `common-V4-ndk` is
installed by a separate empty `libhy450_mali_v4deps` and the blob's ELF check is off. Arm's mapper 4 code needs
`libgralloc_capabilities` + XML config. Arm's `configure` knows Android 13-16: run for 16, plus `libformat/configure`.

**Checked in the output (out/target/product/hy450m):** blob byte-identical to the prepared copy; VINTF check passed
(device manifest: allocator AIDL V2 `IAllocator/default`, native `mapper@5.0/arm`); `mapper.arm.so` exports both
`AIMapper_loadIMapper` and `HIDL_FETCH_IMapper`; the blob's imported `IMapper::getService` symbol is exactly the one the
adapter exports; every NEEDED library exists (vendor, LLNDK or bionic) and **all 508 imported symbols of the blob
resolve** (adapter 13/13, mapper 195/195); `modules.load` = afbd, bifrost_kbase, aic8800; blocklist panfrost;
`ro.hardware.egl=mali`, `ro.hardware.vulkan=mali` (`vulkan.mali.so` and `libOpenCL.so` are symlinks to the blob).
USB image: `~/build/h713/hy450-usb-mali.img` (sha256 e57c2c55…).

**Open until hardware:** kbase probe on the H713 node (clocks/reset/regulator, OPPs), the blob's UK 11.36 against
kbase 11.46 (newer kernel is allowed; incremental rendering is gone in 11.46), whether the blob's mapper 4 calls
succeed on buffers imported through mapper 5 (the shared-table design), graphics.common V4/V7 types coexisting in one
process, AFBC (no gralloc capability XML installed, so uncompressed buffers), SELinux labels for `/dev/mali0`
(permissive for now). Panfrost stays the first boot; the Mali image is the second test.

### Focus on Android 17 (checked 2026-12-05) [C build]
Kernel side done: `hy310-focus-motor.ko` is in `vendor/lib/modules` of both products (homes at probe like stock;
sysfs `motor_ctrl`, `motor_limit`, `motor_state`; see the HY310 tree's `docs/subsystems/focus-motor.md`). Missing:
the IR remote keymap/keylayout (no remote keys are mapped yet at all) and a small focus app that moves the motor on
Focus ± and shows a full-screen focus pattern (the stock `com.htc.manualfocus` dialog is closed source and not reused).

### Cable-only RAM test (prepared 2026-12-05) [C config + build, not run]
First hardware step, before any Android boot: everything over the USB A-A cable into RAM, no stick, no UART
adapter, eMMC never written (the init sets every `mmcblk*` read-only before anything else and mounts nothing from it).
- **Talking back without a UART:** the cable port is USB0 = the MUSB OTG controller, which the stock firmware already
  runs as *device only* (`usbc0 usb_port_type 0`, `udc-controller@4100000`, IRQ 32, reset 52). The mainline dtsi only
  has it as EHCI0/OHCI0 host; the H713 PHY config has `phy0_dual_route`, so a MUSB node with `dr_mode = "peripheral"`
  routes the port to the gadget (`mods/mainline-hy450/ramtest/sun50i-h713-hy450-ramtest.dts`; EHCI0/OHCI0 off).
  The kernel fragment `ramtest.config` adds configfs ACM + NCM + ECM and `U_SERIAL_CONSOLE` (Debian-flavour tree,
  own tree hash, outputs `Image-ramtest.gz`; Android and Debian kernels untouched).
- **Feedback channels:** fbcon on the projected image (results print there), and over the cable a composite gadget
  1d6b:0104 "HY450 RAM test": CDC NCM 10.45.0.1/24 with DHCP for the PC (10.45.0.2), `http://10.45.0.1/`
  (report.txt, dmesg.txt, temps.txt, `POST /cgi-bin/run` runs one command), telnet, and a CDC ACM shell.
  Windows 11 has class drivers for both.
- **Tests (init):** MemTotal + a 1.2 GiB pattern/compare in tmpfs (2 GiB DRAM training), CPU/OPPs, module loads
  (cpu-comm, mips, afbd, panfrost, board-mgr, stk8ba50, focus motor with `homing=0`, AIC8800 + firmware), DRM
  connectors/fb0, Wi-Fi interface, accelerometer raw xyz, hwmon, focus motor +4/-4 msteps (returns to where it was),
  USB host controllers, IR scancodes for 20 s (press Focus+/-, OK, Home: these codes are what the Android keylayout
  needs), 60 s 4-core load with temperatures, then a 1920x1080 focus chart on fb0. A monitor powers off at 95 C.
- **Files:** `re/newos/168` (kernel + AIC8800 for it), `169` (initramfs: Ubuntu noble-updates arm64 `busybox-static`
  1:1.36.1-6ubuntu3.1, sha256 d96535e0..., checked against the signed index; all modules of the tree; AIC8800D80
  firmware; focus chart from `make_focus_pattern.py`), `170` (sunxi-fel: test U-Boot + Image @0x40080000, DTB
  @0x4FA00000, initramfs @0x4FF00000, boot.scr @0x43100000; booti, else power off, never the eMMC).
- **Stick boot, single port:** `WAIT=1 165` makes `hy450-usb-wait.scr`, which polls 5 min for the stick after the
  FEL load. Caveat: the stock DT runs USB0 device-only, so that socket may not supply VBUS to a stick; check
  the port layout first (read-only ADB).

### First boot on the hardware: RAM test run 1 (2026-12-05) [C, device-audit/ramtest-20261205/]
**Mainline Linux 6.18 ran on the HY450 for the first time**, loaded over USB FEL into RAM (eMMC untouched: all
mmcblk read-only, FAT partitions checked afterwards from stock: no `ubootefi.var`, dates unchanged).
- **2 GiB DDR3 trains at 792 MHz:** MemTotal 1 974 068 kB; 1216 MiB pattern written and compared, 0 mismatches.
- **USB0 as a device works** (MUSB node, `dr_mode` peripheral): Windows 11 bound "UsbNcm Host Device" + "USB Serial
  Device (COM5)" by itself; http/telnet at 10.45.0.1 over the A-A cable. This is the no-UART debug channel.
- CPU 4 cores, OPPs 480-1296 MHz, schedutil. All modules load: cpu-comm, mips, afbd, panfrost (GPU at 600 MHz,
  renderD128), board-mgr (fan 2430 rpm), stk8ba50 (accelerometer x=-7 y=-43 z=1000, flat), focus motor (+4/-4
  msteps moved and back, range watcher reads in range, no edge), AIC8800 (wlan0 up).
- Temperatures: idle 59/60 C (CPU/GPU), 4-core load: 74/69 C max after 30 s.
- **IR remote:** receiver works (IRQs counted, raw pulses on /dev/lirc0), but the in-kernel NEC decoder gave no
  scancodes (to check: decoder module loading / rc keymap). Raw NEC decoded on the PC: address 0x02 for all keys,
  **Focus+ 0x0250, Focus- 0x0251, OK 0x020b, Home 0x020d** (check bytes OK). These go into the Android keylayout.
- **Display black:** afbd says "display is not running (AFBD size 0) -- run h713_disp ... in U-Boot". Our test
  U-Boot never brought the display up. Next run: `h713_disp init 0x30 logo` in the boot script (169).
- Init bug: a bare `wait` after the CPU load also waited for the endless monitor/serial loops, so the focus chart
  step was never reached. Fixed (`wait $pids`).

**U-Boot over FEL without a UART, three fixes (hy450test/hy450fel roles, 171):**
1. `BOOTDELAY=-2`: autoboot must not check for keys (floating UART RX).
2. **The real fault:** with the H713 trap-door entry, U-Boot does not detect a FEL boot (`sunxi_get_boot_device()`
   is not BOOT_DEVICE_BOARD), so `fel_booted`/`fel_scriptaddr` stay unset, distro_bootcmd skips "fel" and walks
   on to `mmc_auto`. Fix: `CONFIG_BOOTCOMMAND="source 0x43100000; poweroff"` (our scripts are always there).
3. `EFI_VARIABLE_NO_STORE`: UEFI variables never go to a FAT file on the eMMC.
- Lamp blink codes from the script (`gpio clear/set PB5`) proved where U-Boot stopped. U-Boot's fastboot gadget
  (1f3a:1010) enumerates, but dies when usbipd re-binds it; not needed now that Linux reports over USB.
- The A-A cable back-powers the board: to reset, unplug power **and** the USB cable.
- PC side: usbipd-win 5.3.0 (bind once per device as admin; `attach --auto-attach` keeps 4-4 attached), sunxi-fel
  runs as root in WSL (`wsl -u root`, libusb-1.0-0 installed), ~480 kB/s over FEL (17 MB kernel in ~36 s).

### RAM test run 2 (2026-12-05): display works [C, device-audit/ramtest-20261205-run2/]
- Boot script now runs `h713_disp init 0x30 logo` before booti: **panel up under mainline**, DRM `card0-LVDS-1`
  connected 1920x1080, fb0 1920x1080x32, fbcon text and the **1920x1080 focus chart displayed correctly**
  (confirmed by the user on the wall). Project 0x30 (HY310 panel) is right for the HY450.
- Everything else as run 1 (0 mismatches over 1216 MiB, all modules). Load test 60 s: CPU 77 C, GPU 74 C,
  CPU at 1008 MHz: the mainline dtsi has a passive trip at **75 C** (then 85, 105), so it throttles early.
  Stock throttles at 105 C (our module: 90 C). Tune together with the HY450 OPPs (1512 MHz) later.
- **The whole first-boot chain is proven:** FEL load -> our U-Boot (fixed bootcmd) -> display bring-up -> kernel ->
  panel + USB gadget. Next: Android 17 from the USB stick (its extlinux path needs the same h713_disp step).

### HY450 IR remote: complete key map (2026-12-05) [C: stock customer_ir_fd02.kl + raw NEC from the RAM test]
NEC, address 0x02 (inverse 0xFD -> the stock file name `customer_ir_fd02.kl`); stock numbers are the command
byte in decimal. Measured on the RAM test: 0x50, 0x51, 0x0b, 0x0d (check bytes OK).

| Cmd | Stock key | | Cmd | Stock key |
|---|---|---|---|---|
| 0x1d | POWER | | 0x1f | BACK |
| 0x02 | VOLUME_MUTE | | 0x1e | SETTINGS |
| 0x09 | DPAD_UP | | 0x15 | VOLUME_UP |
| 0x01 | DPAD_DOWN | | 0x11 | VOLUME_DOWN |
| 0x0a | DPAD_LEFT | | 0x0d | HOME |
| 0x08 | DPAD_RIGHT | | 0x45 | MOUSE (vendor) |
| 0x0b | DPAD_CENTER (OK) | | 0x66 | PRJ_BRC_PAIR (BT remote pairing, vendor) |
| 0x50 | PRJ_FOCUS_DN (vendor; the key the user pressed as "Focus+") | | 0x51 | PRJ_FOCUS_UP (vendor) |

For Android 17: an rc keymap for scancodes 0x02xx (NEC) -> Linux KEY_*, then a `sunxi-ir.kl` to Android keycodes;
Focus up/down have no AOSP keycode -> map to spare Linux keys (e.g. KEY_F13/F14) and handle them in our focus app
(motor via `motor_ctrl`, cmd 8/9 as the stock PWM focus keys). Open: why the in-kernel NEC decoder gave no
scancodes in the RAM test (raw lirc decodes cleanly).

### Stock facts for the Android port, read over ADB (2026-12-05) [C]
- **Bluetooth UART:** stock uses `/dev/ttyS1` = `2500400.uart` (`persist.vendor.bluetooth_port`, BT HAL holds it
  open; bluesleep uart irq 44) -> matches our `hy450_btattach` (finds the tty on 2500400.serial).
- **Speaker audio:** stock audio HAL (`/vendor/etc/audio_platform_info.xml`) plays OUT_SPK on card `audiocodec`
  device 0 (= SUNXI-CODEC 2030000.codec); HDMI-out card `sndhdmi`; mixes to OWA/I2S use audiocodec devices 4/5.
  Other stock cards: sndowa1 (2037000 S/PDIF), snddaudio0/1 (2032000/2033000 I2S), TridentALSA (TV audio DSP).
  **Mainline (RAM test): one card, #0 `h713-audio-codec`** -> the Android audio HAL config must name that card.
- **HDMI input numbering:** stock `tvconfig/portmap.cfg` maps ports 1-3 to HDMI1-3; a laptop in the one HDMI socket
  arrives as **HDMI2 / source_id 2 / TvInputHardware hdmi_port=2**. [I] If stock numbers rx port 0 as HDMI1, our
  socket is receiver port **1** (the HY320's value, not the HY310's 0) -> try 1 first when HDMI-in is brought up.
- **Speaker amplifier [C]:** stock codec node `gpio-spk = <&r_pio 0 2 0>` (PL2), `pa_level 1` (active high),
  `pa_msleep_time 160 ms`, `speaker_vol 26`. The mainline dtsi already has `allwinner,pa-gpios = <&r_pio 0 2
  GPIO_ACTIVE_HIGH>` + `pa-stays-on` -> no change needed.
- **HDMI-in port: 1 [C by analogy]:** no HDMI node in the stock DT (the display firmware owns it; display_cfg.xml:
  THalSourceId 3 = HDMI1, 4 = HDMI2). The H713 project's hdmi-in.md: SetSource = 3 + port, and the HY320's port-1
  socket reports source 4 = HDMI2; our laptop arrives as HDMI2 -> `&hdmirx { allwinner,hdmi-port = <1>; }` added to
  mods/mainline-hy450/.../sun50i-h713-hy450.dts (needs syncing into the kernel build's DTS before the next kernel build).

### Keystone for Android 17: design note (research 2026-12-05) [C stock + H713 docs]
- **Stock:** keystone is a GPU warp inside SurfaceFlinger: `/system/lib/libsurfaceflinger.so` (32-bit) links
  `libkeystone.so` (18 KB; also used by stagefright frame capture); the corners live in
  `persist.display.keystone_{lt,rt,lb,rb}{x,y}` (+ `.alias.*` anti-aliasing: edge 20, scale 4).
- **H713 mainline project:** the same warp on the GPU (`h713-warp`: projective homography from eight per-mille
  corner insets, ported from the stock `getKeyStoneMatrix`, panfrost render node, HDMI capture as dma-bufs);
  auto keystone `h713-keystone` from the accelerometer (needs the board's axis map: our three-pose measurement).
- **Plan for ours:** a final homography pass in SurfaceFlinger's client composition (RenderEngine draws the
  composed frame through a 3x3 matrix; forces GPU composition while keystone is non-zero), driven by our own
  properties; corner math written from the projective-geometry definition (no vendor code, no copy of h713-warp
  unless its licence allows). HDMI-in passthrough needs the same warp on the video plane (later).

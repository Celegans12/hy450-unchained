# Video decoding on our Android 17 (started 2026-12-07)

What decodes what on the HY450 under our own Android 17 (mainline 6.18), and how hardware AV1 gets in.
Kernel/ffmpeg/Codec2 files written 2026-12-07, **not built, not run on the device yet**.

## Hardware: two decoders [C]
| Block | Stock (Android 11) | Mainline 6.18 (our kernel) |
|---|---|---|
| **Allwinner VE "Cedar"** @ 0x01c0e000 | `sunxi-ve.ko` + CedarC `libvdecoder.so` / OMX: H.264, HEVC, MPEG-1/2/4, VC-1/WMV, VP6/VP8, **VP9** (VE+0x500, driven by `libawvp9HwAL.so`), MJPEG, AVS, RealVideo | **cedrus** (`sunxi-cedrus.ko`): H.264, HEVC (10-bit decoded, top 8 bits out), MPEG-2, VP8, VP9 profile 0 (H713 patch 0292) |
| **Google AV1 core** @ 0x01c0d000 | `google-ve.ko` (`/dev/cedar_go`) + `libawav1.so` / `OMX.allwinner.video.decoder.av1` (listed up to 1920x1080) | **hantro, H713 variant** (`sunxi_h713_av1_*.c`, upstream H713 series 0301-0307) - in our tree, but **disabled** (dtsi `status = "disabled"`, `CONFIG_VIDEO_HANTRO` off) |

### Identification of the AV1 block [C]
- Stock DT node `av1@1c0d000`: compatible `allwinner,sunxi-google-ve`, reg 0x01c0d000 (+0x02001000 = CCU page), **IRQ SPI 107**, clocks `bus_ve bus_av1 av1 mbus_av1`, resets `reset_ve reset_av1`, **IOMMU master 5**, power domain `pd_av1@4` (`re/newdrivers/gpu/dt_h713may.dts:659`; our unit's stock DT has the same address/IRQ/IOMMU, `re/newos/out/hy450.decomp.dts:949`).
- `google-ve.ko` is only a door: "User mode GOOGLE VP9/AV1 device interface", mmap of the registers, IRQ wait, clocks, IOMMU address ioctls (`re/drivers-tv/dis/google-ve.str`). All decode logic is in `libawav1.so`.
- `libawav1.so` (`~/ota-work/tree/july/vendor/lib/`) is Hantro-lineage software (DWL/CWL layer: `CWLReadAsicID`, `DWLReadAsicConfig`, `Vp9DecContainer`, `Vp9AsicRun`) with Google **"BigSea"** register classes (`VP9DecBigSeaControl::SwRegistersToBigSeaRegisters`, 816-byte packed image), a 3880-bit reference-decompressor config (`PdecSwRegs(ac_int<3880>)`) and `TransformGoogle10BitToP010`.
- Upstream (cstenger + the H713 tree, binding `allwinner,sun50i-h713-av1.yaml`): **Google AV1 decoder core, ID register 0x0003b16d, AV1 baseline (Main) profile**; "a sibling of the VPU981 with the same CDF layout and much of the same register vocabulary", but registers are one packed 1168-byte bit vector, references always stored compressed (bit 3879 of the decompressor config = intra block copy, matching the 3880-bit `PdecSwRegs` above), display picture from the secondary output (NV12 8-bit, P010 with LSB-aligned samples for 10-bit), film grain applied by the core. Runs from the VE's module clock and needs the VE's bus clock/reset; **stalls above 432 MHz**.
- **Verdict: not register-compatible with Rockchip's VPU981, but the same family; mainline already drives it through hantro with an H713-specific variant.** Upstream measured it bit-exact against libdav1d (16 basic + 37 coding-tool clips incl. film grain, superres, 4K, 10-bit; soaks; seeks) through GStreamer `v4l2slav1dec` and VA-API (libva-v4l2-request) [S: H713 tree patch 0303, 2026-10].
- Why it is off upstream (0310, 14.10.2026): the AV1 core sits behind the VE's bus. After a **damaged** H.265 stream cedrus must release its IOMMU ports; doing that while an AV1 stream is open cost AV1 frames or stopped the SoC, so while an AV1 stream is open the ports stay blocked and **the VE is dead until the AV1 stream closes**. The reset-guard (0305-0307, built in: `CONFIG_SUNXI_VE_RESET_GUARD=y`) already prevents the SoC hang from codec switches. Two decodes at once plus a damaged stream is rare on a projector.
- Side effect of switching it on (0315): with an enabled AV1 node cedrus runs PLL_VE at **432 MHz instead of 600 MHz** (-28 %). Upstream at 432 MHz: H.264 1080p 105 fps, VP9 1080p60 189 fps, HEVC 2160p 8-bit 49 fps on the engine alone; H.264 2160p30 drops to ~24-27 fps. Panel is 1080p, so 4K H.264 is the only real loss.

## The software gap we had [C]
- `c2.ffmpeg.av1.decoder` opened **libdav1d**, not ffmpeg's `av1`: `avcodec_find_decoder(AV_CODEC_ID_AV1)` returns the first AV1 decoder in `libavcodec/codec_list.c` (libdav1d line 683, av1 line 687). libdav1d has no hwaccel, so `hw = no` and software decode. (The 2026-12-06 log line "ffmpeg's built-in av1 decoder only works through a hwaccel" was wrong about which decoder ran; the freeze then was the missing audio.)
- Our patch 0003 already carries `libavcodec/v4l2_request_av1.c` and the av1dec.c hooks, but it is not compiled (`CONFIG_AV1_V4L2REQUEST_HWACCEL 0`, not in Android.bp). It compiles cleanly against bionic's uapi (which has the V4L2 AV1 controls and `V4L2_PIX_FMT_AV1_FRAME`).
- The v4l2request hwcontext probes every media device for the coded format, so cedrus (no AV1F) and hantro sit side by side without configuration. Its capture-format table has NV12 but not `V4L2_PIX_FMT_P010_LSB`, so **10-bit AV1 cannot use the hwaccel** yet.

## Route and files (2026-12-07, not applied)
Kernel (`mods/mainline-hy450/patches-av1/`, `git apply --check` OK on the current 6.18.38 tree fbe0a05a):
- `0910-arm64-dts-h713-hy450-switch-the-av1-decoder-on.patch`: `&av1 { status = "okay"; };` in our board dts.
- `0911-media-verisilicon-allow-cache-hints-on-the-decoder-capture-queue.patch`: hantro `dst_vq->allow_cache_hints = 1` (same fix as 0904 for cedrus; without it the CPU copy of each frame out of write-combined memory eats a core).
- `android-av1.config`: `CONFIG_VIDEO_HANTRO=m` (`VIDEO_HANTRO_SUNXI=y` is the default; pulls `v4l2-h264`, `v4l2-jpeg` as modules, vmlinux unchanged). Module name `hantro-vpu.ko`; ueventd loads it by modalias; it defers until cedrus has bound.

Userspace (`mods/android-hy450/patches/`):
- `0040-ffmpeg-av1-v4l2-request-hwaccel.patch` (external/ffmpeg): builds `v4l2_request_av1.c`, `CONFIG_AV1_V4L2REQUEST_HWACCEL 1`. `git apply --check` OK; av1dec.c + v4l2_request_av1.c pass `clang -fsyntax-only` with the new config against bionic.
- `0041-ffmpeg_codec2-av1-on-the-v4l2-av1-decoder.patch` (external/ffmpeg_codec2): `ffmpeg_hwaccel_find_decoder()` opens ffmpeg's `av1` (+ v4l2request hwaccel) when (a) `persist.vendor.ffmpeg_codec2.v4l2.request=true` and `persist.vendor.ffmpeg_codec2.v4l2.av1` (default true), (b) some `/dev/video0..63` m2m device lists `AV1F` on OUTPUT (probed once; no directory listing, so no new SELinux/seccomp need), (c) the av1C, if present, says profile 0 and 8-bit. Else libdav1d as before. Also `c2.ffmpeg.av1.decoder.secure` (YouTube + Widevine L3, like 0009). `git apply --check` OK, ffmpeg_hwaccel.c passes `clang -fsyntax-only -Wall -Wextra`.

Known limits / open items:
- **10-bit AV1** stays on dav1d (too slow). Fix later: add `PL10` to the hwcontext table and shift samples left by 6 on transfer (gives P010), or convert in the component. YouTube serves 8-bit AV1 to SDR displays, so low priority.
- A stream whose csd has no av1C and turns out 10-bit fails (no software path in ffmpeg's `av1`). Escape hatch: `setprop persist.vendor.ffmpeg_codec2.v4l2.av1 false`.
- ffmpeg's v4l2request AV1 hwaccel has not been run against this driver by anyone (upstream used VA-API and GStreamer) [I]. First live test decides.
- Damaged H.265 next to an open AV1 stream: VE dead until the AV1 stream closes (see above).

## Formats: stock vs ours [C unless marked]
| Format | Stock OMX | Ours today | After AV1 work | Matters on a projector? |
|---|---|---|---|---|
| H.264 | HW, 4K | Cedrus HW (VE 600 MHz) | Cedrus HW, VE 432 MHz | **High** (everything) |
| HEVC 8-bit | HW, 4K | Cedrus HW | same | **High** (local files, Plex, IPTV) |
| HEVC 10-bit | HW | Cedrus decodes, top 8 bits out [S, not tried on HY450] | same | Medium (4K HDR rips; panel is SDR, 8-bit out is fine) |
| VP9 profile 0 | HW (VE) | Cedrus HW (XML max 2048x2048) | same | **High** (YouTube) |
| VP9 profile 2 (10-bit) | HW [I] | software ffmpeg vp9 (slow) | same | Low (YouTube sends it only to HDR displays) |
| **AV1 8-bit** | HW (google-ve), listed up to 1080p | **off** (dav1d too slow) | **HW (hantro)** | **High** (YouTube prefers AV1; more services follow) |
| AV1 10-bit | HW | off | dav1d software (slow) | Low |
| VP8 | HW | Cedrus HW | same | Low (old WebM, WebRTC) |
| MPEG-2 | HW, 1080p | Cedrus HW (c2.ffmpeg.mpeg2) | same | Low-medium (DVD rips, DVB recordings, mostly interlaced) |
| MPEG-4 ASP / Xvid / DivX / H.263 | HW, 1080p | software (c2.ffmpeg.mpeg4/h263) | same | Low (old AVI); software is fine up to 720p, 1080p probably OK on 4 cores |
| VC-1 / WMV / MS-MPEG4 | HW | no Codec2 component (players like VLC/Kodi use their own software decoders) | same | Low |
| AVS, RealVideo, VP6, FLV1, MJPEG | HW | none / software | same | Negligible |
| Deinterlacing | OMX opens `/dev/deinterlace`, which this board's DT does not have ("open deinterlace failed, we not to use deinterlace"); `deint_clk` belongs to the TV display pipeline (HDMI-in) | none | none | Low: only MPEG-2/H.264 interlaced TV material; VLC/Kodi deinterlace in software |

**Recommendation:** do AV1 (this page) for build 2. Nothing else is worth hardware work: MPEG-4/VC-1 in hardware would need a cedrus port reverse-engineered like VP9 (weeks) for formats that software or the players already handle; a hardware deinterlacer does not exist on this board. Small optional items: raise the c2.ffmpeg.vp9 size limit if 4K VP9 is ever wanted (engine does 1080p60 at 189 fps, 4K untested); 10-bit AV1 via a P010_LSB transfer (above).

## Integration list for the lead (exact changes)
1. **Kernel**: add `patches-av1/0910`, `0911` to the HY450 kernel patch set (after 0904) and `CONFIG_VIDEO_HANTRO=m` + `CONFIG_VIDEO_HANTRO_SUNXI=y` to `~/build/h713/mainline/patches/kernel/board/android.config` (or pass `patches-av1/android-av1.config` as a second fragment). `160_stage_kernel.sh` already copies every `.ko` (hantro-vpu, v4l2-h264, v4l2-jpeg come along). Check after the build: `modinfo hantro-vpu.ko`, `fdtget sun50i-h713-hy450.dtb /soc/av1@1c0d000 status` = okay (today's DTB says disabled).
2. **`re/newos/161_install_hy450_tree.sh`**: add `[0040]=external/ffmpeg [0041]=external/ffmpeg_codec2` to the `REPO` map. Until then the script skips them ("not mapped yet - skipped"), so builds before integration are unaffected.
3. **`device/magcubic/hy450/media/media_codecs_ffmpeg_c2.xml`**, after `c2.ffmpeg.vp9.decoder` and after the vp9 `.secure` entry respectively:
   ```xml
   <MediaCodec name="c2.ffmpeg.av1.decoder" type="video/av01">
       <Alias name="OMX.ffmpeg.av1.decoder" />
       <Limit name="size" min="2x2" max="2048x2048" />
       <Limit name="alignment" value="2x2" />
       <Feature name="adaptive-playback" />
   </MediaCodec>
   ```
   ```xml
   <MediaCodec name="c2.ffmpeg.av1.decoder.secure" type="video/av01">
       <Limit name="size" min="2x2" max="2048x2048" />
       <Limit name="alignment" value="2x2" />
       <Feature name="adaptive-playback" />
       <Feature name="secure-playback" required="true" />
   </MediaCodec>
   ```
   Keep `c2.android.av1-dav1d` and `c2.android.av1` disabled in `media_codecs_google_c2_video.xml`, so c2.ffmpeg.av1 is the only AV1 decoder (it falls back to dav1d by itself). Update `media/README` (AV1 is back via hantro; the "built-in av1 decoder" sentence was wrong: it was libdav1d).
4. **device.mk**: nothing required (`persist.vendor.ffmpeg_codec2.v4l2.request=true` is already set; `...v4l2.av1` defaults to true). Fix the stale comment at line 58 if wanted.
5. **own-os-next-build.md**: item 11 becomes "AV1 in hardware (video-decoding.md)"; add the 432 MHz VE note to item 12.

## Live test plan (lead runs; no stick write needed)
Kernel/DTB come over FEL (`175_run_android_fel.sh`), so a new kernel + DTB is a RAM-only change.
1. Build the kernel with step 1, FEL-boot it with the existing stick. vmlinux should be unchanged (only new modules), so the stick's modules load; confirm `dmesg | grep -i -E "Unknown symbol|disagrees"` is empty.
2. Load the new modules by hand (the stick's /vendor has none of them):
   ```
   adb push hantro-vpu.ko v4l2-h264.ko v4l2-jpeg.ko /data/local/tmp/
   adb shell su -c 'cd /data/local/tmp; insmod v4l2-h264.ko; insmod v4l2-jpeg.ko; lsmod | grep -q videobuf2_vmalloc || modprobe -d /vendor/lib/modules videobuf2_vmalloc; insmod hantro-vpu.ko'
   adb shell su -c 'dmesg | grep -i -E "hantro|av1|cedrus" | tail -20; for d in /sys/class/video4linux/*; do echo $d $(cat $d/name); done; grep -i -E "107|av1|hantro" /proc/interrupts'
   ```
   Expect a cedrus line naming 432 MHz, hantro probed (no "Failed to init"), a new video node.
3. Userspace without a stick write: build `libavcodec`, `libffmpeg_utils` and the ffmpeg c2 service from the patched tree (or the APEX), push to /data/local/tmp, bind-mount over the files inside `/apex/com.android.hardware.media.c2.ffmpeg/` (as with libavutil on 2026-12-06), bind-mount the edited `media_codecs_ffmpeg_c2.xml` over `/vendor/etc/`, then restart the codec service and media (`killall android.hardware.media.c2-service-ffmpeg; stop media; start media` or a framework restart).
4. Test files (make on the PC, copy to /sdcard/Movies):
   - `ffmpeg -i src.mkv -t 60 -vf scale=1920:1080 -c:v libsvtav1 -preset 8 -crf 30 -g 120 -an av1-1080p30.mp4` (and `-r 60` for 1080p60, `scale=1280:720` for 720p)
   - film grain: add `-svtav1-params film-grain=8`; 10-bit (must fall back to dav1d): `-pix_fmt yuv420p10le`
   - regression set on cedrus at 432 MHz: H.264 1080p60, HEVC 1080p, VP9 1080p (`-c:v libvpx-vp9`).
   Play with VLC (hardware decoding = MediaCodec) or the YouTube app. Logcat to confirm: `openDecoder: ... hw = yes`, `V4L2 AV1 decoder present`, ffmpeg's "Using V4L2 media driver hantro... for AV1F" (or similar). The 10-bit clip should log `AV1 profile 0 high_bitdepth 1: software (dav1d)`.
5. Measure for 2 min each, AV1 vs VP9 at 1080p: `top -H -d 2 -p $(pidof android.hardware.media.c2-service-ffmpeg)` (codec CPU %), AV1 IRQ rate from `/proc/interrupts` (= decoded fps), YouTube "Stats for nerds" (codec av01, dropped frames), CPU temperature (`/sys/class/thermal/thermal_zone0/temp`), and `dmesg` for "frame processing timed out" / IOMMU faults. Baseline: VP9 1080p took 43-66 % of a core after the cache fix.
6. Coexistence: start an AV1 video, then an H.264 one in a second app/PiP if possible; seek 20 times; `dmesg` must stay clean.
7. Rollback: boot the previous FIT; nothing on the stick changed.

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
| MPEG-4 ASP / Xvid / DivX / H.263 | HW, 1080p | software (c2.ffmpeg.mpeg4/h263); **VE path built 2026-12-12, not yet run** (kernel 0924 + 0055/0056, see "MPEG-4 Part 2 in the VE") | same | Low (old AVI); software is fine up to 720p, 1080p probably OK on 4 cores |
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

## Why stock decodes faster (2026-12-07 night) [C unless marked]
Measured on both systems with the same clips (zerocopy-work/clips: h264_1080p.mp4, hevc_2160p.mp4) and the same
NDK tool; stock: `re/newos/stock_decode_probe.sh` + `stock_decode_split.py` (traces device-audit/decode-gap-stock/),
ours (build 2c, CPU idle on, CPU max 1512): `re/newos/200_decode_profile.sh` (device-audit/decode-profile-*).
Static side: stock vendor (libOmxVdec, libvdecoder, libawh264/h265, sunxi-ve.ko) decompiled with Ghidra 12.2
(scratchpad cedarx/, from a copy of the backup's super.img).

| Same clip | Stock | Ours | Stock per frame | Ours per frame |
|---|---|---|---|---|
| H.264 1080p | 126 fps | **112.7 fps** | engine ~6.6 ms, CPU 0.25 ms, no gaps | engine ~4-6 ms, then **~2-3.5 ms idle gap** (software) |
| HEVC 2160p | 66.9 fps (**writes 1080p**) | 48.2 fps (writes 4K) | engine ~13.5 ms | engine ~18 ms back to back, plus 4-10 ms gaps |
| H.264 1080p30 (old clip) | - | 93.8 fps (80 at the 1320 cap) | | one VE irq per frame; ~3.5 ms gap |

- **The video engine is the VE (Cedar), not Mali**; 432 MHz on both. Stock's engine is not faster at 1080p H.264.
- **Gap 1 - one frame at a time** (*corrected 2026-12-08: true for VP9/VP8/AV1 only; B-frame H.264/HEVC were already pipelined, see "Frames in flight" below*): our engine idles ~45-50 % of the time between frames while the frame goes back
  through FFmpeg (`v4l2_request_post_process` waits for the CAPTURE buffer), Codec2 and the app before the next
  request is queued. Stock's OMX keeps the engine fed from its own decode thread (submit thread buffers up to 16
  frames ahead, drain thread hands frames out; libOmxVdec `submitThreadEntry` 0x19e1c / `decodeThreadEntry`
  0x19fd4 / `drainThreadEntry` 0x1a020). A faster CPU shrinks our gap (1320 -> 1512 MHz: 80 -> 94 fps).
- **Gap 2 - 4K:** stock scales every stream above 1080p down to 1920x1080 inside the engine (`anSetScaleDownParam`
  0x1f4d8, polyphase mode 2): the panel is 1080p, so it never writes 4K frames. Its H.264/HEVC libraries also
  have an AFBC path (see "Kernel follow-up" below; it is the display-facing frame format, not only references).
- **Not the cause:** slice-header parsing (stock uses the VE bit reader per field, no faster), IOMMU (both),
  DRAM mode/VE_CTRL (same), VE clock (same), output layout (linear on both).
- **Small, unknown:** stock writes H.264 FUNC_CTRL (VE+0x220) = 0x2000400; cedrus writes 0x7 (bit 10 unknown).

### Kernel follow-up (2026-12-07 late, offline; nothing run on the device)
- **VE version [C decomp, value I]:** libVE VeInitialize 0x14d60 reads VE+0xf0; if 0 or 0x16670040 it takes
  VE+0xe0 as the high and VE+0xe4 as the low word. The codec libs test the high word. The stock libVE chip table
  has (0xe0 0x33110, 0xe4 0x12011) at a 432 MHz default clock (our VE clock), and Vp9Initialize hard-codes the
  same pair, so the H713 is probably 0x33110/0x12011. Test module prints it at probe (one insmod).
- **AFBC [C]:** enabled by VConfig+0x74 (1 = when width >= 1920 or height >= 1088, 2 = always); stock OMX sets it
  to 1 (ctx+0xb8 = VConfig+0x74, just before anSetScaleDownParam). H.264: high word in {0x30210, 0x33010,
  0x33110} and progressive ([I] frame_mbs_only) and >= 1920x1088. HEVC: high word from 0x30210 up ([I] upper end
  ~0x3be13 from Ghidra's pointer arithmetic) (HevcSetNewRef 0x27d70, flag ctx+0x2cf8). The flag goes into FbmCreate (frame buffer layout) and an "AFBC" header (0x43424641,
  0x40020, w/h, block counts) is written per frame for the display: the frames the DE scans out are AFBC, not
  just the references. Adding it to cedrus = VE AFBC write registers (not identified yet), a new buffer layout,
  and AFBC scanout + a DRM modifier in the afbd driver. Weeks; low value at 1080p (stock's engine is not faster
  there). Not started.
- **4K -> 1080p in the engine is already in our kernel [C source]:** patches 0271-0288 (polyphase scaler,
  per-buffer full-size reconstruction) for H.264 and HEVC. Userspace selects it with S_SELECTION(CAPTURE, CROP =
  visible size) and S_FMT(CAPTURE NV12) smaller than the coded size (range 1x-4x, ENUM_FRAMESIZES reports it).
  FFmpeg never asks: it sets CAPTURE to the coded size. Draft FFmpeg patch:
  `~/build/h713/cedrus-test/ffmpeg-v4l2request-scale-down.DRAFT.patch` (not built). Each CAPTURE buffer gets a
  private 4K reconstruction (~12.4 MB) while scaling. VP9 uses the same scaler and SDRT registers (libawvp9HwAL
  VP9SetSecReg 0x237bc): opt-in in the test module (vp9_scale=1, untested).
- **FUNC_CTRL bit 10 [C where, meaning unknown]:** set only at init (H264InitFuncCtrlRegister 0x1cb44) and by
  stock VP8 (0x17118); never cleared or named. Bit 25 is a start-code mode the vendor clears per slice. HEVC CTRL
  bit 31 (DDR consistency) is set by stock on every picture for high word 0x31010/0x33010/0x33110
  (HevcSetOutputConfigReg 0x2a74c); cedrus sets it only on the scaled path.
- **Test module** `~/build/h713/cedrus-test/sunxi-cedrus-test.ko` (tree 08e74e5b, vermagic matches), patches
  0917 (version log), 0918 (`avc_ctrl_bit10`, `hevc_ddr_consistency`, live, default off), 0919 (`vp9_scale`);
  not in the series. Device plan: `~/build/h713/cedrus-test/device-test.txt`.

### Frames in flight (2026-12-08, patches 0046 + 0047, tested live) [C]
- **0046** (external/ffmpeg): `AVV4L2RequestDeviceContext.ext_async`; zero-copy frames leave
  `v4l2_request_post_process` without the CAPTURE wait, the caller waits with the new public
  `av_v4l2request_frame_wait(frame)`. The hwaccel puts a wait hook in the frames context while it owns the queues
  and clears it at uninit (after its flush waited for every request). MMAP/copy frames keep the old wait.
- **0047** (external/ffmpeg_codec2): zero-copy frames go into a small queue and are sent on (after the wait) only
  when `persist.vendor.ffmpeg_codec2.inflight` later frames (default 2, max 4, 0 = old behaviour, read per decoder
  open) have been queued; capped at output delay - 2 (MPEG-2's constant 3 -> 1). Flush/stop drop held frames, EOS
  and drain send them first. Also fixed: flush/stop now clear `mPendingWorkQueue` (stale entries made MPEG-2 drop
  63 of 275 frames after a seek once frames were held).
- **Correction of "Gap 1" above:** the old split metric (OUTPUT qbuf -> irq) did not see that H.264/HEVC clips with
  B-frames already had the next request queued (FFmpeg's reorder delay). Exact accounting with the vb2
  buf_queue/buf_done events (200_decode_profile.sh/.py, "exact:" line, since 2026-12-08) and the irq interval:
  the engine needs **~6.7-7.0 ms per 1080p H.264 frame** (same as stock's ~6.6) and 18.5 ms per 4K HEVC frame;
  it was already ~busy on those clips. The real serial gap was on streams without reordering: **VP9 (and VP8,
  AV1)**, where the engine needs only ~4 ms but waited for every frame to go out.
- Fast-mode fps of a 300-frame clip includes ~0.25-0.4 s of decoder start (frames context, first pool
  allocation): the steady engine rate is higher than the fps figure (see table).
- Results (codecbench fast fps, CPU 1512 MHz, 93-98 C), before -> after: H.264 same clip 116.8 -> 126.7,
  h264_1080p30 108.7 -> 114.8, HEVC 4K 49.7 -> 51.9, **VP9 1080p60 109.2 -> 182.3**, HEVC 1080p 163 -> 206,
  **VP8 77.7 -> 101.9, AV1 158.7 -> 201.5**, MPEG-2 126.5 -> 129.8; paced CPU unchanged. Raw data in
  `mods/android-hy450/inflight-work/results/` (base = build 2c as booted, if2f = 0046/0047 inflight 2, if0f =
  inflight 0). Bit-exact: plain checks identical for H.264, HEVC 1080p/4K, VP8, VP9, MPEG-2, AV1 and both
  reschange clips; with seek every frame after the seek identical, the frames before the flush an exact prefix
  (2-3 fewer: the frames in flight at the flush are discarded, as MediaCodec flush allows); with inflight=0 all
  hashes incl. seek equal the baseline.

### 1080p scale-down in the VE (2026-12-08, patches 0048 + 0049, tested live) [C]
- **0048** (external/ffmpeg, on 0046; rewrite of the kernel session's draft): device-context `max_width/max_height`,
  frames-context `visible_width/height` (from avctx). When the visible picture is larger, the hwcontext sets
  CAPTURE CROP = visible size and S_FMT(CAPTURE, NV12) = the fit-inside size (aspect kept, even) before any
  buffer exists; a driver/codec without a scaler returns the coded size and everything is reset (VP9, VP8, AV1,
  MPEG-2, 10-bit HEVC stay full size). post_process sets the frame to the scaled size without crop. Frames
  contexts log their external CAPTURE slot count at uninit.
- **0049** (external/ffmpeg_codec2): `persist.vendor.ffmpeg_codec2.max_output` = WxH (default 1920x1080, `0` = off,
  read per decoder open; also applies to the copy path and .secure). Codec2 reports the scaled size
  (`video params changed - 1920 x 1080`, crop 1920x1080), zero-copy works: gralloc's 1920x1080 NV12 block has
  chroma at 1920 x 1080 exactly, matching the driver.
- **Correct:** frame hashes repeat across runs; zero-copy and copy path give the same hash (HEVC 4K 988bd5e7);
  frame 100 vs a CPU bicubic downscale of our full-size decode: PSNR 49.9/50.0 dB (HEVC 4K clips), 52.2 (H.264
  4K test clip), 42.2 (HEVC 1440p, 0.75x); 3840x1600 -> 1920x800 (aspect kept). PNGs:
  `mods/android-hy450/inflight-work/results/scale/`. Every <=1080p check/seek hash unchanged (results/scale_on vs
  if2f). Kernel: 6-11 CAPTURE slots per 4K session (each with a 12.4 MB private reconstruction).
- **But it is not faster - slightly slower** (vb2-exact engine time 18.6 -> 19.7 ms per 4K HEVC frame): fast
  same_hevc_2160p 52.0 -> 48.8, hevc_2160p30 50.2 -> 47.6, H.264 4K test 26.2 -> 25.5 fps; paced 4K30 keeps up
  either way (29.8 fps, codec service ~20 %, same late-frame counts). The VE still decodes the full-size
  reconstruction and writes the scaled copy on top. **So stock's 4K advantage (13.5 ms/frame) is not the 1080p
  output; the remaining suspect is its compressed (AFBC) references** (fix option 3).
- Kept on by default because the 1080p frames are what the panel shows: 4 x less to compose per frame, ~50 MB
  less buffer memory per 4K session, and the V8 video plane needs a mode-size framebuffer. Switch off with
  `setprop persist.vendor.ffmpeg_codec2.max_output 0` if raw 4K decode speed matters more.
- DCI 4096x2160 (H.264 and HEVC) fails to configure with and without the scale-down (not caused by it; the media
  XML allows 4096x4096, cause not looked at).

### Fix options (ranked)
1. ~~Keep 2-3 frames in flight~~ done (above): VP9 1080p60 ~110 -> ~180 fps; H.264/HEVC were already pipelined
   by the reorder delay (+3-7 %).
2. ~~Decode >1080p streams straight to 1080p~~ done (0048/0049, above): correct, but ~5 % slower in the engine,
   not the source of stock's 4K speed.
3. AFBC frames (large job, see above; needs the afbd driver too). Research done 2026-12-12, see next section.
4. FUNC_CTRL bit 10: A/B with the test module's `avc_ctrl_bit10`.

### AFBC research (2026-12-12, offline; test module built, not run)
Decompiles in `re/afbc/decomp/` (stock libVE/libawh265/libawh264/libfbm, decd.ko, hwcomposer.ares.so, MIPS
display.bin).
- **VE [C]:** libVE FUN_0001680c with the AFBC flag on IC 0x33110: `VE_MODE |= BIT(4)|BIT(12)|BIT(29)`,
  clear bits 26/27 (bit 29 cleared when off). H.265 (flag on for >= 1920 wide or >= 1088 high): primary
  format code 5 in VE+0xec, VE+0xc4/0xc8 = 0, frame-info luma slot = AFBC buffer base, chroma slot unused
  (polyphase mode: one shared out_w*out_h/4 buffer). **8-bit unscaled H.265 has no secondary output: the AFBC
  primary is also the reference, so AFBC cuts writes and MC reads.** AFBC primary + linear secondary is used
  by stock for scaled/10-bit. H.264 AFBC goes through the scale/rotate output next to the normal
  reconstruction [I]: display-only, not planned.
- **Layout [C]:** Arm AFBC YUV420 8-bit, 16x16, split, sparse (= DRM_FORMAT_YUV420_8BIT +
  AFBC 16x16|SPARSE|SPLIT); (h + 4) rows (top_crop 4); size = blocks x 400 + 0x420 (1080p 3,265,056 B).
- **Display [C]:** the AFBD video source reads AFBC: VideoInfo word 23 = compress (stock HWC
  setCompressEnable), word 16 = 2; the firmware's NRWinNode_AfbdConfigure then sets AFBD+0x010 bit 31 with
  format 1 and no strides; decd.ko does the same (0x83 in the top byte, bit 4 clear, chroma address 0). Bit 31
  of 0x010 is "compressed" (why 0x83000013 broke the linear HDMI path). Open: the 4-row offset.
- **Estimate [I]:** stock at 432 MHz 256 vs ours 216 -> with t = c/f + m, AFBC cuts the memory part ~22 %;
  ours with AFBC at 600 MHz ~280 fps (range ~255-285).
- **Early test:** `re/afbc/make_afbc_test.sh` -> `~/build/h713/vefreq-test/cedrus-afbc` (0923 + `force_sd`,
  `afbc_ref` switches; `afbc_ref=2` logs header bytes), copy `re/afbc/module/sunxi-cedrus-afbc.ko`
  (sha256 e0136ace). AFBC reconstruction + linear secondary output; hashes must equal the 0923 references.
  Steps after it: cedrus AFBC capture format, afbd format/modifier, gralloc capability + Mali AFBC-YUV read
  check (gate), FFmpeg/Codec2 mapping, drm_hwcomposer modifiers.

## MPEG-4 Part 2 / H.263 in the VE (2026-12-12, built, not yet run on the device)
Goal: beat stock's 113 fps on mpeg4_1080p30 (ours: 94 fps in software, 5 frame threads ~35 % busy).
- **Sources [C]:** Allwinner's own CedarX MPEG-4 decoder is open (github allwinner-zh/media-codec,
  `sunxi-cedarx/SOURCE/plugin/vdecoder/mpeg4`, 2015, LGPL-2.1; clone `~/build/h713/mpeg4-ref/media-codec`) and
  matches the H713 firmware's libawmpeg4normal.so register for register (Ghidra decompiles in
  `~/build/h713/mpeg4-re/out/<lib>/decomp.c`: Mp4SetVopInfo, Mp4SetVbvInfo, Mp4SetPacketInfo,
  Mp4MallocDecodeBuffer). No chip-specific branch applies to our VE (only 0x1619/0x1663 get fdc_qac_in_dram).
  libvdpau-sunxi mpeg4.c and Florent Revest's 2016 RFC (lkml 1608.3/01039) are the same minimal subset (no
  resync markers, no matrices). No upstream or mailing-list cedrus MPEG-4 work beyond that RFC.
- **How the engine works [C source/decompile]:** MPEG engine (VE_MODE 0), VOP header at +0x104, FSIZE/PICSIZE,
  side buffers MBH (+0x138, 2 KiB per MB row; B-VOPs read the co-located P vectors), DC/AC (+0x13c, 64 B per MB
  column), not-coded flags (+0x144, 16 B per MB row, written by P-VOPs). It decodes **one video packet per
  trigger** (start type 0xd, MB count in bits 8-22, bit 31 = packet boundary) and parses no packet/GOB headers:
  the vendor parses each one on the CPU between interrupts. Data partitioning and RVLC: not in hardware (vendor
  refuses them). GMC: affine warp registers +0x160..0x17c + GMC vectors in MV5/MV6, up to 3 points.
  Quarter-sample chroma rounding has three 2-bit modes in VE_CTRL picked per encoder (Xvid vs DivX version).
  The vendor writes the picture through the rotate path (CTRL bit 8, rotate addresses = reconstruction);
  cedrus' MPEG-2 way (reconstruction + MC_NO_WRITEBACK) is used, `mpeg4_rot_out=1` switches for an A/B.
- **Design:** HY450-private uAPI `hy450-mpeg4-ctrls.h` (identical copies in the kernel driver dir and
  libavcodec): OUTPUT 'HM4V' = one VOP per request, picture control (u8 array), packets control (dynamic u32
  array: bit offset, first MB, MB count, quant). FFmpeg finds resync markers / GOB start codes; cedrus chains the
  packets from its interrupt handler (`irq_continue`), so a VOP is one job. Unverified features are opt-in:
  `persist.vendor.ffmpeg_codec2.v4l2.mpeg4.qpel/.gmc/.interlaced` (default false);
  `persist.vendor.ffmpeg_codec2.v4l2.mpeg4=false` = software (hash comparisons). A stream the VE refuses
  (judged from the VOL in csd) keeps FFmpeg's frame threads.
- **Artifacts:** kernel 0924 (series, after 0923; built module `~/build/h713/mpeg4-work/cedrus-mpeg4/`,
  vermagic 6.18.38 = running tree ecfeb92b); Android 0055 (ffmpeg) + 0056 (ffmpeg_codec2), not yet in the 161
  REPO map; built files + device scripts + test clips + procedure: `mods/android-hy450/mpeg4-hw/` (TEST.md).
- **Not verified:** everything on hardware. Packed DivX (no sample clip), qpel/GMC/interlaced exactness.

### AFBC direct display path (2026-12-12, live-tested) [C]
Work dir `re/afbc/direct/` (edit scripts 02/04, build 03/05/11, device scripts swap.sh, afbd-swap.sh,
afbc-live.sh, afbc-test.sh, vis.sh, onscreen.sh; GPU test `gputest/afbcgpu.c`; dump analyser).
- **Kernel 0940 (cedrus):** CAPTURE format `V4L2_PIX_FMT_SUNXI_AFBC8` ('SXA8', `hy450-afbc.h`) for 8-bit HEVC with
  no crop or scaling: the capture buffer is the engine's AFBC primary output and reference (luma slot = buffer,
  chroma slot = shared aux buffer). Test switches: `afbc_check=1` (1:1 linear shadow + per-frame FNV hash in
  dmesg), `afbc_dump=N` (+ sysfs `afbc_dump_afbc` / `afbc_dump_nv12`), `afbc_cap=0` hides the format.
- **Kernel 0941 (afbd):** video-0 takes `YUV420_8BIT` + AFBC 16x16|SPARSE|SPLIT; CTRL 0x83000103, Y = base,
  C = 0, strides/crops 0, record words 16 = 2 / 23 = 1, src y 0 or 4. The afbd module can be swapped live
  (stop framework + composer, rmmod hdmirx/afbd, insmod, start; Wi-Fi drops ~1 min).
- **Android 0058 (ffmpeg) / 0059 (ffmpeg_codec2):** `persist.vendor.ffmpeg_codec2.afbc=true` -> HEVC zero-copy
  into gralloc **forced format 0x0409810c** (YUV420_8BIT_I + AFBC + SPLIT + SPARSE), blocks (ALIGN(h+4,16)+16)
  rows, frames cropped at top 4. No gralloc, Mali or drm_hwcomposer change was needed.
- **Layout facts:** body offsets start at 0x20000 (header array 0x1fe00 aligned up) with a fixed 384-byte stride
  (sparse); the top 4 bits of header word 0 are not offset bits (vary per block). Picture = rows 4..1083.
- **Gate passed:** the Mali-G31 (g15p0 blob) samples the AFBC frame through EGLImage with the same RGB as the
  linear frame (max difference 0); one row-shift off gives 23 dB, so the 4-row crop is exact.
- **Bit-exact:** kernel check hashes of every AFBC frame = linear path (hevc_1080p30 300/300, seek 382/382).
- **Speed (codecbench fast, GPU consumer, 77-88 C, interleaved):** AFBC 261-280 fps (median ~272) vs linear
  187-231 (median ~226); stock 256. Scaled 4K/1440p, 10-bit, H.264 unchanged (stay NV12).
- **Paced:** codecbench paced: codec service 14.6 vs 15.6 % of a core, late 2 vs 2; on screen (AOSP `codec -T`,
  video plane): codec 14-25 / 17-23 %, SurfaceFlinger 16-20 / 17-19 %, composer 6-7 % both (CPU-neutral; the gain
  is engine time and memory traffic).
- **On screen:** the video layer is DEVICE on video-0 as AFBC (src crop y = 4); SurfaceFlinger screenshot correct.
  The firmware did not answer record republications in this session (1 s timeout for linear and AFBC alike).
  **Panel check passed (user, 2026-12-12 02:29-02:31, vis.sh twice): AFBC and linear identical - colours, no artefacts, timestamp box at the same height (4-row crop right with afbc_rec=0).**


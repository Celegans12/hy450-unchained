# Video zero-copy (V2) and display overlay (V8)

Design page for the two video items left to reach stock's video efficiency (own-os-next-build.md, "Video:
plan to reach stock's performance"). Written 2026-12-07. Labels: *[C]* code/measurement, *[I]* inference.

## Where we are (build 2b + live V1, 2026-12-07)
```
VE (cedrus / AV1 core) --decodes into--> its own MMAP capture buffers (v4l2-request hwcontext)
  --av_hwframe_map (0042)--> CPU copy (swscale NV12->NV12, 0043) --> C2 output block (gralloc NV12, CMA)
  --> Surface --> SurfaceFlinger --GPU composes (one RGB layer)--> AFBD primary plane
```
- The copy is the per-frame cost: codec service 35-64 % of a core at 1080p, 86 % at 4K (HEVC 4K 24 fps, cannot
  keep up) [C codecbench].
- The GPU composes every video frame because the composer never used the AFBD video plane (V8) [C].

## V8: the video plane (composer side) - patch 0032, written, not yet tested
- The AFBD driver already has a second plane: `video-0`, DRM_PLANE_TYPE_OVERLAY, NV12/NV16 linear, immutable
  zpos 1, under the RGB primary (zpos 0..2); the RGB channel is laid over the video when the primary's zpos > 1
  [C sun50i-h713-afbd.c]. Constraints for a decoded frame: framebuffer exactly the mode size (1920x1080), pitch =
  width, chroma pitch = luma pitch, no scaling, contiguous memory below 4 GB [C atomic_check].
- drm_hwcomposer had overlays off (`ro.vendor.hwc.use_overlay_planes=0`, from the Panfrost days when buffers were
  scattered), takes planes primary-first and sets zpos = plan index, so the video layer would leave no plane for
  the UI and the primary would get zpos 1 [C LayerToPlaneJoiningPlan, DrmAtomicStateManager].
- 0032: planes sorted by zpos (mutable ones by their maximum), mutable planes placed above the fixed planes
  below them, `vendor.hwc.use_overlay_planes` overrides at run time (read per frame).
- Expected: full-screen 1080p video (YouTube, players) on the video plane, the UI on the primary above it; the
  GPU only composes the UI when it changes. Scaled video, 4K and picture-in-picture stay GPU-composed (the plane
  does not scale).
- Test: apply 0032 to the tree, `m android.hardware.composer.hwc3-service.drm`, bind-mount over the APEX binary,
  `setprop vendor.hwc.use_overlay_planes 1`, YouTube: `dumpsys SurfaceFlinger` shows the video layer DEVICE,
  SurfaceFlinger CPU 19 % -> low, picture and UI correct; `setprop ... 0` back.

## V2: zero-copy decode (codec side) - design
**Why not hand the decoder's buffers to SurfaceFlinger directly:** a C2 block handed to a Surface comes back to
the BufferQueue, not to the decoder: the decoder has no "released by the display" callback, so it would reuse a
capture buffer that is still on screen. Android's own V4L2 codec (ChromeOS v4l2_codec2) solves it the other way
round, and so should we [I]:

**The VE decodes straight into buffers from the codec's output pool.**
1. ffmpeg v4l2-request hwcontext: an external-buffer mode. The CAPTURE queue uses `V4L2_MEMORY_DMABUF`; each
   frame's buffer comes from a callback (`get_buffer(opaque) -> dma-buf fd + release`) instead of
   `VIDIOC_CREATE_BUFS` + MMAP. The frame's AVBuffer free callback releases the pool block.
2. ffmpeg_codec2: the callback fetches a C2GraphicBlock from the output pool (NV12, usage HW_VIDEO_DECODER |
   HW_COMPOSER -> CMA via patch 0010, contiguous as cedrus needs), passes its dma-buf fd, and keeps a map
   AVFrame buffer -> block. `outputFrame` sends that block as the output buffer: no fetch, no copy.
3. References: the decoder keeps AVFrame refs to blocks it still references; a block on screen and in the DPB
   at once is fine (both only read it). Output delay / pool depth must cover DPB + display (VP9 8 refs, AV1 7,
   + ~3 in flight): C2 `output.delay` ~16.
4. Geometry: cedrus wants a 32-byte-aligned pitch (0291) and whole macroblock rows (1088 for 1080p): allocate the
   block at the aligned size, crop to 1080; S_FMT with gralloc's stride. AV1 core: same via hantro.
5. Fallbacks: `.secure` decoders (decrypt path unchanged), software decoders, and any S_FMT/QBUF failure ->
   today's map+copy path (property switch `persist.vendor.ffmpeg_codec2.zerocopy`).

**Together with V8**, a full-screen 1080p frame then goes VE -> CMA block -> AFBD video plane with no CPU or GPU
touching it, which is what stock does with its own OMX + HWC.

**Size:** ffmpeg hwcontext external-buffer mode (~1 day), ffmpeg_codec2 pool/callback plumbing (~1 day), tests
across H.264/HEVC/VP8/VP9/AV1, seek/flush, resolution change, secure path (~1 day). Live-testable without an
image: the codec service binary is swapped by bind mount (as for V1).

## V2 implementation (2026-12-07, patches 0044 + 0045, not yet device-tested)
Work dir `mods/android-hy450/zerocopy-work/` (a/ b/ source copies, `tools/` build + check scripts, `device/`
live scripts, `clips/`, `out/`, `results/`). Patches: `0045-ffmpeg-v4l2request-external-dmabuf-capture-buffers`
(external/ffmpeg), `0044-ffmpeg_codec2-zero-copy-decode-into-output-blocks` (external/ffmpeg_codec2). Both
`git apply --check` clean on ~/aosp17 and syntax-compiled with the modules' own soong clang flags (0 warnings,
`tools/02_syntax.sh` + `tools/ninja_cmd.py`). **Not in 161 until the device round passes.**

Kernel facts it relies on [C, 6.18.38 tree 7dfc8f9a]:
- Both VE devices are behind the IOMMU (`iommus = <&iommu 0 1>` on ve, `<&iommu 5 1>` on av1), so imported
  buffers need not be physically contiguous (CMA only matters for the V8 scan-out).
- cedrus NV12 capture honours a **larger user bytesperline** (aligned to 32) and aligns the height to 16
  (1080 -> 1088); chroma at bytesperline x height. H.265 10-bit appends a 2-bit plane (extra_cap_size), which
  the gralloc NV12 block does not have -> that case falls back to MMAP automatically (size check).
- The H713 AV1 core (hantro variant): capture NV12, height aligned to 32, bytesperline = ALIGN(width, 32)
  (hantro recomputes it, so gralloc's stride must already match: 1920 does). *Correction from the device
  round:* the driver's NV12 capture sizeimage includes the AV1 motion vectors after the picture (3525632 at
  1080p), so the post-processor shadow-buffer reading of the source was wrong for this case [C].
- vb2 keeps a DMABUF attached to its slot after DQBUF; it re-attaches only when a different dma-buf is queued
  on the slot (videobuf2-core __prepare_dmabuf). V4L2 finds references by slot (timestamp = slot + 1).
- Output pools: a block sent to the client is disowned (IGBA, BufferTypes.cpp DisownIgbaBlock) or no longer
  held (BufferQueue pool), so ffmpeg keeping it as a reference never cancels it; the pool can however hand
  the same buffer back once the display released it while ffmpeg still references it.

ffmpeg (0045): `AVV4L2RequestDeviceContext` (device hwctx made public) with `ext_probe_format`,
`ext_get_buffer`, `ext_release_buffer`. frames_init asks the caller for its block layout at the driver's
aligned size, sets the caller's pitch, re-reads the format and only switches to DMABUF when pitch, chroma
offset (pitch x rows) and size all match; else MMAP as before. CAPTURE slots: table of up to 48, slot =
V4L2 index, bound to one buffer id (dma-buf inode) while a frame uses it; unknown buffers take a never-used
slot, a new slot (CREATE_BUFS count=1 while streaming) or the least recently used idle one. A buffer the
pool returns while it is still a live frame is held back (up to 16) and another one requested. A frame
freed while V4L2 still owns its slot (QUERYBUF QUEUED: flush, error) keeps the buffer until the driver is
done (checked at the next get_buffer, released at uninit). Frames carry the buffer in data[2]. Also fixed:
the CAPTURE queued mask used `1 << index` on a 64-bit mask (UB above 31).

ffmpeg_codec2 (0044): installs the callbacks on the V4L2 request device unless `persist.vendor.ffmpeg_codec2.zerocopy`
is false, the decoder is `.secure`, or the output is YV12. Probe: fetch one block at the driver's size, read
its C2PlanarLayout (must be linear NV12), dma-buf size by lseek. get_buffer: fetch a block, fd = handle
data[0] (Arm gralloc share_fd), id = fstat inode. outputFrame sends the block itself, cropped to the picture;
a frame output a second time (VP9/AV1 show_existing_frame) is mapped and copied into a new block. Zero-copy
sessions allocate every block at the aligned size (no pool reallocation between paths) and raise the output
delay (pool depth) to 16; VP8/VP9's delay was a constant and is now settable. Usage stays CPU_READ|CPU_WRITE
(+ the surface's consumer usage, HW_COMPOSER -> CMA via 0010).

**Device round 2026-12-07 16:40-16:50** (build 2b over FEL, codec service + 3 libs bind-mounted, build
sha256 30c5ca70 / bd593cf4 / c667b397 / e509a8a7; results `zerocopy-work/results/20261207-1640`) [C]:
- **Bit-exact:** frame hashes zero-copy == copy path for H.264, HEVC, HEVC 4K, VP8, VP9, AV1 (falls back,
  see below), plain and with mid-stream flush + seek, and for both resolution-change clips (H.264 TS
  720p->1080p, VP9 WebM 720p->1080p; a new frames context and probe per size). The only hash mismatch (AV1
  seek) was one extra pre-seek frame leaving before the flush; every frame after the seek matched.
- Log: "Decoding into external buffers (DMABUF): 1920x1088, pitch 1920" (720p: 1280x720; 4K: 3840x2160),
  "N frames without a copy, 0 copied", output delay 16; no slot/collision errors, no kernel messages.

| Clip (codecbench) | fast fps zero-copy / copy | paced: codec service % of 1 core | paced: total CPU of 4 cores | late (paced) |
|---|---|---|---|---|
| H.264 1080p30 10 Mbit | **119** / 87 | **14** / 47 | 16 / 25 % | 5 / 6 |
| HEVC 1080p30 | **165** / 80 | **14** / 47 | 16 / 25 % | 4 / 5 |
| VP8 1080p30 | **82** / 47 | **15** / 43 | 17 / 33 % | 11 / 11 |
| VP9 1080p30 | **101** / 61 | **15** / 46 | 18 / 25 % | 6 / 9 |
| **HEVC 2160p30** | **48** / 24 | **19** / 87 | 22 / 37 % | **16 / 300 (keeps up now)** |
| AV1 1080p30 (fallback) | 44 / 44 | 43 / 43 | 24 / 24 % | 23 / 20 |
(late = startup frames within the 100 ms slack; temperatures 88-95 C during the run.)

- **AV1 does not go zero-copy yet:** the hantro AV1 capture format is NV12 1920x1088 pitch 1920 like ours,
  but its sizeimage is 3525632 = picture 3133440 + `hantro_av1_mv_size` 392192: the motion vectors are
  stored behind the picture in the capture buffer, which a gralloc NV12 block has no room for (a taller
  block would move gralloc's chroma plane). The hwcontext's size check catches it and uses MMAP + copy
  (bit-exact, as before). Fix needs a kernel change: MVs in per-slot aux buffers for the H713 AV1 variant
  (like hantro's postproc shadow buffers), then sizeimage = picture only. Not done.

- **YouTube by eye (16:58, user confirmed the picture):** with AV1 hidden from the codec list for the
  session (`device/no-av1.sh`), YouTube played Big Buck Bunny on c2.ffmpeg.vp9.decoder zero-copy: codec
  service 11.7 % of a core (copy path 35-56 %), SurfaceFlinger 20 %. YouTube's quality switch 1080p ->
  854x480 mid-stream worked; at 854 wide gralloc's pitch is 896 and cedrus took it (chroma at 896 x 480).
  With AV1 visible YouTube picks AV1 and runs the copy fallback (service ~81 % on that 4K-class stream).
- VLC 3.7.2 is no test player here: it hangs on its loading screen at ~125 % CPU without opening a decoder
  (READ_MEDIA_VIDEO granted to it for the test, user OK).
- **Registered in 161 (16:59):** [0044]=external/ffmpeg_codec2 [0045]=external/ffmpeg. Zero-copy is on by
  default in the next image; `persist.vendor.ffmpeg_codec2.zerocopy=false` switches it off.

- **AV1 zero-copy: kernel patch 0914 (17:00-17:04).** Reading the H713 AV1 code: it keeps reconstruction,
  header and motion vectors per reference slot in its own buffers (sunxi_h713_av1_hw.c, slot[][SLOT_MV]) and
  writes only the NV12 display picture into the capture buffer; the 392192 extra bytes came from hantro's
  generic VPU981 sizing (hantro_try_fmt adds hantro_av1_mv_size) and were never used. 0914 adds a variant
  flag `av1_mv_internal` (set for sun50i_h713_av1_variant) that leaves them out: AV1 CAPTURE = 3133440 bytes
  at 1080p. Module built out of tree for the running 2b kernel (7dfc8f9a + 0912 + 0914, tools/12_hantro_build.sh,
  container h713-build), swapped live (rmmod/insmod, `/data/local/tmp/zc/hantro-vpu-0914.ko`, back to the
  old one: insmod /data/local/tmp/hantro-vpu-hints-nokmap.ko). Results [C]: hashes zero-copy == copy (plain;
  after the seek all 270 frames equal), **fast 44.8 -> 73.8 fps, paced codec service 44 -> 16 % of a core**,
  no kernel messages; **YouTube AV1 zero-copy: codec service 20 %** (copy fallback ~81 % on the same video);
  picture confirmed by eye by the user (answer given in the main projector session, relayed 2026-12-07).
  0914 is in mods/mainline-hy450/patches-av1 and in mainline/patches/kernel + series after 0912 (dry run
  clean on 2c's tree).

Open: 1088-row blocks vs V8's "fb = mode size" check, HEVC Main10 stays on MMAP. The copy path's AV1 speed
here (44.8 fps) is below the 77 fps measured at 15:50; not investigated (zero-copy replaces that path).

Test tools: codecbench `check` mode (FNV hash of every frame's visible pixels; `check 0 seek` flushes after 90
samples and seeks to 1 s), `device/zc-live.sh on|off|status` (bind mounts over the APEX files, original
SELinux labels), `device/zc-test.sh check|perf|all`, host `tools/08_device_round.sh push|on|test|off`.

## Not in V2/V8
- VE clock 600 MHz while no AV1 stream is open (V4): +13 % at 4K, only useful once the copy is gone.
- HEVC Main10 as P010: the video plane takes 8-bit NV12/NV16 only.

## V8 status after the live tests (2026-12-07 17:15)
- Works: with 0032 + `vendor.hwc.use_overlay_planes=1`, YouTube's video and UI are both DEVICE (video on
  `video-0`, UI on the primary above it), SurfaceFlinger 19 % -> 12 %.
- **Open: the video plane shows black and white.** Saturation reapplied over THal_Vp_SetSaturation after the
  descriptor (right after the re-arm, and 1 s / 2 s later) succeeds but changes nothing (draft
  `mods/mainline-hy450/patches-av1/0913-UNPROVEN-...draft`, not in the series). Upstream's note
  (doku/nachtlog/I3) says that RPC alone gives colour, so look elsewhere.
- Difference to upstream's working case (h713-tv's warp, `userspace/h713-tv/main.c` warp_alloc): their NV12
  frame is a dumb buffer with the chroma **exactly** at pitch x height after the luma; ours is an Arm gralloc
  NV12 block whose chroma offset comes from its PlaneLayout (possibly 1088-row aligned). Next round:
  (1) log the composer's BufferInfo for the video layer (format, pitches, offsets, sizes);
  (2) allocate the codec's NV12 blocks with chroma right below 1080 rows (or test with a dumb-buffer frame
  through the composer) and compare; (3) with V2's 1088-high blocks the plane's "fb = mode size" check
  also needs a crop path.

## V8 next round (prepared 2026-12-07 20:15, offline)
- **Unknown so far [C]:** whether the chroma gain byte (PROC +0x508 [23:16]) is really 0 while our video plane
  is up. It was never read on our device (no /dev/mem, no debugfs in our kernel). Upstream's grey picture
  (doku/nachtlog/I3) was gain 0x00, but their "plane on, nothing set" state read 0x4C with colour. Our reapplied
  SetSaturation 60 changed nothing, so the gain theory and the chroma-address theory are both still open.
- **Test display driver** `~/build/h713/afbd-test/sun50i-h713-afbd.ko` (2c tree 08e74e5b, same vermagic;
  patch `mods/mainline-hy450/patches-av1/0915-UNPROVEN-...draft`, made by `0915-afbd_v8.py`):
  1. one `V8:` dmesg line per enable of a memory frame: format, fb size, source size, pitches, offsets, Y and C
     addresses, C-Y, gain word;
  2. sysfs `/sys/bus/platform/drivers/sun50i-h713-afbd/*/video_regs` (source-0 registers, route +0x500..0x50c,
     the VidDec record) and `chroma_gain` (read; write = test knob for the gain byte);
  3. accepts V2's padded decoder blocks (fb up to ALIGN(1080,16) = 1088 rows when the source rectangle is exactly
     the mode) and publishes the picture size, not the block size, in the VidDec record.
  It is loaded over FEL only: `AFBD_KO=<path>` in 175 puts it into the RAM disk that preinit loads before Android.
- **Composer:** build 2c's composer already contains patch 0032 (the tree had it applied when 2c was built,
  binary 16:31). It is off by default (ro.vendor.hwc.use_overlay_planes=0); `setprop vendor.hwc.use_overlay_planes 1`
  switches it on live with no composer restart, so no framework or audio restart and no speaker thump.
- **Reading the result:** gain 0x00 and colour after `chroma_gain 0x4c` means the firmware drops the gain for
  VidDec frames and the fix belongs in the enable path. Gain already non-zero, or still grey after the knob,
  means compare C-Y with the gralloc layout (1920x1080 -> 2073600, 1920x1088 -> 2088960) and check the
  chroma data.

## V8 result (2026-12-07 21:55) [C]
- Cause of the black-and-white video: the chroma gain byte PROC +0x508 [23:16] is 0x00 for decoded video
  (memory frames); the chroma address is correct (Y + 1920 x 1088 for the zero-copy blocks). Setting 0x4c by hand
  gave colour (user confirmed) and the firmware keeps it.
- Fix: kernel patch 0915 (sets a zero gain byte to 0x4c when a memory frame is enabled; also accepts the
  1088-row decoder blocks and keeps the diagnostics). Registered in the kernel series. Composer 0032 registered
  in 161 and on by default for Mali builds (`vendor.hwc.use_overlay_planes=1`).
- Still to verify on the next boot: colour without the hand-set gain (fix module built, not yet booted).

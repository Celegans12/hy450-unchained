# AFBC frames for HEVC/H.264 on the H713 VE (research 2026-12-12)

Labels: [C] = read in code (Ghidra decompiles in `decomp/`), [I] = inferred, [M] = earlier measurement.
Nothing here was run on the projector at the time of writing.

## Files
- `decomp/` - Ghidra decompiles: stock libVE, libawh265, libawh264, libfbm, libvdecoder, libOmxVdec (2026-12-07 set);
  new: `decd.ko.c` (stock display driver), `hwcomposer.ares.so.c` (stock HWC), `display.bin.c` (MIPS display
  firmware, July build, base 0x8b100000).
- `DumpDecomp.java`, `MipsPick.java` - Ghidra headless scripts (working copies in WSL `~/afbc-re`).
- `make_afbc_test.sh` - copies `cedrus-0923` into `~/build/h713/vefreq-test/cedrus-afbc` and adds the test switches
  (first attempt moved aside as `cedrus-afbc-try1-failedbuild`).
- `cedrus-afbc-test.diff` - the change. `module/sunxi-cedrus-afbc.ko` - sha256 e0136ace6e78b092a0615816162c248c3656ee62e08d24972793bc28a48cb91c
  (vermagic 6.18.38, built in h713-build).

## 1. VE side
**Top-level bits [C, libVE FUN_0001680c, called from VeEnableVe/VeReset]:** with the AFBC flag (VeSetEnableAfbcFlag,
ctx+0x20) on IC 0x33110/0x12011, decoder types 0x115 (H.264) and 0x116 (H.265): `VE_MODE (VE+0x00) |= BIT(4) |
BIT(12) | BIT(29)`, `&= ~(BIT(26) | BIT(27))`; flag off clears BIT(29). Single-bit meanings unknown; copied as a set.

**When stock turns it on [C]:** H.265 (`HevcSetNewRef` 0x27d70, ctx+0x2cf8): width >= 1920 or height >= 1088
(VConfig+0x74 == 1, set by stock OMX), 8- and 10-bit. H.264: IC in {0x30210, 0x33010, 0x33110}, progressive
(frame_mbs_only), >= 1920x1088.

**H.265 programming [C, `HevcSetOutputConfigReg` 0x2a74c, `HevcDecodeOneSlice`, libfbm]:**
- pixel format 0x1c -> primary format code 5: `VE+0xec = secondary_fmt | 5 << 4` (code 5 = what cedrus calls NV21);
- `VE+0xc4` (chroma length) and `VE+0xc8` (strides) stay 0 (FbmGetBufferSize returns nothing for AFBC);
- 8-bit unscaled: no secondary output (H265 CTRL bit 9 clear);
- frame-info SRAM slot per picture: luma slot = AFBC buffer base; chroma slot not written. In polyphase scaler mode
  (mode 2) every frame's chroma slot gets one shared buffer of out_w*out_h/4 bytes.
- **The AFBC picture is also the reference**: AFBC cuts the write and the MC reads; no linear secondary needed for
  decoding. Stock runs AFBC primary + linear secondary for scaled and 10-bit streams (its 4K->1080p path).

**H.264 [I]:** AFBC on enables the scale/rotate (secondary) output pointed at the AFBC buffer (H264 CTRL bit 9 set,
bit 8 cleared; `VE+0xe8 |= BIT(29) | EXT`; primary format 5): an extra display output next to the normal
reconstruction, no saving on references. Left out (H.264 already 168 vs stock 126).

**Layout [C, libfbm FbmCreateBuffer, per-frame header]:** Arm AFBC YUV420 8-bit, 16x16 blocks, split, sparse
(DRM: `DRM_FORMAT_YUV420_8BIT` + `AFBC_FORMAT_MOD_BLOCK_SIZE_16x16 | SPARSE | SPLIT`, the set mainline DE3 AFBC uses
for Allwinner VE output). Rows = h + 4 (header top_crop = 4). Size = blocks*400 + 0x420 (16 B header + 384 B body
per block); 1080p: 120 x 68 = 8160 blocks -> 3,265,056 B. Only the base is programmed; header entries carry the
body offsets. Arm gralloc's size for this layout is 544 B smaller (header area aligned to 1 KiB): allocate h+4 rows
plus slack, cedrus checks the plane size. The 32-byte "AFBC" header (magic 0x43424641) goes into the metadata buffer
(sunxi_metadata), not the frame; our display path does not need it.

## 2. Display side
**The AFBD video source reads AFBC [C, three sources agree]:**
- stock HWC: `isAfbcBuffer` -> `VideoInfo::setCompressEnable` writes record word 23 (+0x5c) = 1; `setPictureInfo`
  writes word 16 (color_format) = 2 when compressed;
- MIPS firmware: b_compress_en -> compress_mode 0x280000 -> compress format 1 (`FUN_8b12d79c`, `FUN_8b12c1ac`);
  `UpdateInputFrameBuffer` (0x8b1a9200) passes it on; `NRWinNode_AfbdConfigure` (0x8b1a3c58) sets AFBD+0x010 bit 31,
  format byte from color_format (2 -> 1), skips the stride/crop writes;
- decd.ko `dec_reg_video_channel_attr_config`, compressed case: bit 4 cleared, format byte 1, top byte 0x83, block
  geometry set, strides 0; `frame_item_create` passes chroma address 0.
- Explains doku/76: bit 31 of 0x05600010 = "compressed" (why 0x83000013 broke the linear HDMI path).

**afbd driver for an AFBC frame:** record word 16 = 2, word 23 = 1, republish; `Y0 (0x070)` = buffer base,
`C0 (0x084)` = 0; `VIDEO_CTRL (0x010)` = 0x83000103 instead of 0x03000013; no stride/crop writes; SIZE_M1/BLOCK_M1 as
today. **Open: the 4-row offset** (stock HWC `setOutputWindow(0, 0, w, h)` does not pass it): test with a known edge;
if 4 rows low, try record words 6/7 or the 0x030 crop.

**DRM:** advertise `DRM_FORMAT_YUV420_8BIT` with the Arm AFBC modifier on video-0, `format_mod_supported`;
atomic_check allows AFBC only for that format and checks the fb size against the vendor formula.

**Android:** gralloc (hy450.xml has AFBC off) - allow VPU write, DPU read, GPU read of AFBC YUV420 8-bit. **Gate:**
SurfaceFlinger adds GPU-texture usage to video buffers, so the Mali-G31 must import and sample AFBC YUV, or client
composition (scaled video, PiP, screenshots) breaks. drm_hwcomposer: modifier from mapper metadata,
`DRM_MODE_FB_MODIFIERS`, only planes listing format + modifier. ffmpeg_codec2: zero-copy only, HEVC 8-bit unscaled,
AFBC blocks of height h+4 plus slack, property default off. FFmpeg hwcontext: new capture format -> DRM descriptor
with the modifier, no CPU mapping. V4L2: private fourcc (e.g. `V4L2_PIX_FMT_SUNXI_AFBC8 'SXA8'`) in our uapi header
and FFmpeg.

## 3. Expected gain
Per 1080p frame: picture write 3.13 MB linear vs 0.13 MB headers + 3.13 MB x r (r = lossless ratio, 0.5-0.7 typical
for film [I]) -> 1.7-2.3 MB; MC reads ~4-6 MB linear [I], ~0.6-0.85 of that with AFBC; engine traffic ~7-9 MB ->
~4.5-7 MB. Calibration [M]: ours 216 fps @432, 235 @600; stock (AFBC) 256 @432. Model t = c/f + m: c = 571 MHz*ms,
m = 3.31 ms, compute 0.95 ms @600. Stock @432: 3.91 ms = 1.32 compute + 2.59 memory -> AFBC cuts memory ~22 %. **Ours
with AFBC @600: 0.95 + 2.59 = 3.54 ms -> ~280 fps** (~255-285), assuming stock's whole equal-clock lead is AFBC (step 0
checks). Display scanout also saves ~1.5 MB per vsync.

## 4. Plan
**Step 0 - cheap test (module ready):** AFBC private reconstruction + linear secondary output (stock's own
combination). Switches (0644): `force_sd=1` (8-bit H.264/H.265 always through private reconstruction + secondary,
also 1:1); `afbc_ref=1` (8-bit H.265 reconstruction in AFBC: VE_MODE bits, primary format 5, chroma length/strides 0,
luma slot = reconstruction, shared aux buffer in the chroma slot; latched at decoder open); `afbc_ref=2` (same, logs
the first 32 header bytes of finished frames). Capture stays linear NV12: hashes must equal the 0923 references.
```
adb push sunxi-cedrus-afbc.ko /data/local/tmp/
setprop ctl.stop vendor.media.c2.ffmpeg; rmmod hantro_vpu; rmmod sunxi_cedrus
insmod /data/local/tmp/sunxi-cedrus-afbc.ko; insmod /data/local/tmp/vf-hantro.ko; setprop ctl.start vendor.media.c2.ffmpeg
P=/sys/module/sunxi_cedrus/parameters
a) both 0: = 0923 (HEVC 1080p ~235, 4K ~66), hash check of the 10 clips
b) echo 1 > $P/force_sd: tiled split, expect ~212
c) echo 2 > $P/afbc_ref: short HEVC 1080p run; dmesg | grep afbc: header word 0 (body offset) >= 0x1fe00 and
   growing; no VE timeout/recover, no IOMMU/DMA errors; hash = reference
d) echo 1 > $P/afbc_ref: codecbench fast HEVC 1080p x3, compare with a) and b)
e) echo 0 > $P/force_sd (afbc_ref stays 1): HEVC 2160p -> 1080p fps vs 66.0, hash check
f) swap back to the 0923 module
```
Reading it: the tiled split cost 0.46 ms/frame net, so direct AFBC time <= t(d) - 0.46 ms; d) clearly above b)
(>= 240 fps) -> AFBC references pay off. e) above 66 fps -> AFBC on the scaled 4K path wins with no display work.
c) without headers or with different hashes -> suspects VE_MODE bits 26/27/4/12, H265 CTRL bit 31, the aux buffer.

**Step 1 - cedrus:** 0924 (if e wins) AFBC reconstruction on the scaled path; 0925 AFBC capture format for HEVC 8-bit
unscaled (vendor size formula at h+4; luma = chroma slot = capture buffer; buf_prepare checks size).
**Step 2 - afbd:** format + modifier on video-0, record words 16/23, CTRL 0x83000103, C0 = 0, the 4-row test (first
with a KMS test client on a dumped AFBC frame). **Step 3 - gralloc + Mali** (the gate). **Step 4 - FFmpeg + Codec2.**
**Step 5 - drm_hwcomposer.** **Step 6 - verification** (panel vs the linear path).

## 5. Risks
VE_MODE bits 4/12/29 copied as a set; the 4-row AFBD offset is open; every record change is a firmware signal event
(one froze the capture before, doku/76 11.3) - switch linear/AFBC once per session, not mid-stream; GPU must read AFBC
YUV (step 3 gate); the video plane does not scale (AFBC display only for full-screen 1080p; 4K stays on the scaled
path); gralloc's size is 544 B below the vendor's; 10-bit HEVC not covered; H.264 AFBC gives no reference saving [I].

Sources: lists.infradead.org/pipermail/linux-arm-kernel/2024-June/933224.html (mainline DE3 AFBC modifiers);
forum.libreelec.tv/thread/25283-allwinner-h6-hevc (Jernej: HEVC AFBC speeds up decoding on the H6).

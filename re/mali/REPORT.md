# libGLES_mali.so r20p0: kernel interface and compatibility with newer kbase (offline RE, 2026-12-01)

[C] = confirmed from disassembly. [I] = inferred.

Scripts 01–15 and raw outputs are in this folder. Key files:
- `ioctl_sites.txt`, `kbase_ioctl_switch.txt`, `disp_35f9a8.txt`, `gralloc_check_2858a4.txt`
- full disassemblies: `libGLES_mali.dis`, `mali_kbase.dis`

## 1. Kernel interface
- **Call sites [C]:** `ioctl@plt` is at 0xb94760. There are 36 direct `blx` calls, all inside 0x35e000–0x361000, plus one veneer tail call (GET_DDK_VERSION). Each one is a thin wrapper that loads the fd, then the request, then calls ioctl.
- **kbase ioctls the blob uses (magic 0x80) [C]:**

| nr | request | name |
|---|---|---|
| 0 | 0xC0048000 | VERSION_CHECK |
| 1 | 0x40048001 | SET_FLAGS |
| 2 | 0x40108002 | JOB_SUBMIT |
| 3 | 0x40108003 | GET_GPUPROPS |
| 4 | 0x00008004 | POST_TERM |
| 5 | 0xC0208005 | MEM_ALLOC |
| 6 | 0xC0108006 | MEM_QUERY |
| 7 | 0x40088007 | MEM_FREE |
| 8 | 0x40148008 | HWCNT_READER_SETUP |
| 9 | 0x40188009 | HWCNT_ENABLE (legacy) |
| 12 | 0x8004800C | DISJOINT_QUERY |
| 13 | 0x4010800D | GET_DDK_VERSION |
| 14 | 0x4010800E | MEM_JIT_INIT (16-byte `_11_5`) |
| 15 | 0x4020800F | MEM_SYNC |
| 17 | 0x80048011 | GET_CONTEXT_ID |
| 18 | 0x40048012 | TLSTREAM_ACQUIRE |
| 19 | 0x00008013 | TLSTREAM_FLUSH |
| 20 | 0x40108014 | MEM_COMMIT |
| 21 | 0xC0208015 | MEM_ALIAS |
| 22 | 0xC0188016 | MEM_IMPORT |
| 23 | 0x40188017 | MEM_FLAGS_CHANGE |
| 24 | 0x40208018 | STREAM_CREATE |
| 25 | 0x40048019 | FENCE_VALIDATE |
| 27 | 0x4010801B | MEM_PROFILE_ADD |
| 38 | 0x40088026 | MEM_EXEC_INIT |

- **hwcnt-reader ioctls (magic 0xBE) [C]:** also used.
- **Kernel side [C]:** the `kbase_ioctl` switch in `mali_kbase.ko` (at 0x1d570) accepts all of the above. For nr 14 it accepts both the 8-byte and the 16-byte form. It also has nr 31 and a non-standard nr 50, which the blob never uses.
- **MEM_JIT_INIT struct [C]:** u64 va_pages, u8 max_alloc, u8 trim, u8 group_id, padded to 16 bytes. This is the `_11_5` layout, with no `phys_pages` field.
- **JOB_SUBMIT [C]:** atom stride is 48, the pre-renderpass atom_v2 layout.
- **Soft jobs [C]:** JIT_ALLOC is 0x209 and JIT_FREE is 0x20a, set through `core_req` at +44, with `nr_extres` at +32.
  - The r20 kernel copies JIT info in 40-byte items [C].
  - Newer kernels expect 48-byte items [I].
- **Tracking page [C]:** mapped with `mmap(0, 0x1000, PROT_NONE, MAP_SHARED, fd, 0x3000)`.

## 2. Handshake
- **What the blob sends [C]:** version 11.17. It requires the kernel's major to be exactly 11 and accepts any kernel minor ≥ 17.
- **What the r20 kernel replies [C]:** min(client, 17).
- **Result:** a newer kernel passes the handshake.

## 3. Dependencies
- **Libraries it needs [C]:** libcutils, graphics.common@1.0/1.1/1.2 plus the -V1-ndk, libnativewindow, liblog, libm, libc, libdl, libz, libc++. It is built SYMBOLIC and BIND_NOW.
- **Exports [C]:** 647 `gl*` functions, 112 `egl*` functions, plus `mali_egl_image_*`, `mali_gralloc_format_capabilities`, `osup_*` and others.
- **Gralloc handle [C]:** the blob reads the Arm gralloc `private_handle_t` directly:
  - version 12, numFds 2, numInts 53
  - magic 0x3141592 at +20
  - share_fd at +12
  - plane info at +0x58

  So the blob and gralloc must always be swapped together [I].
- **gralloc.ares.so [C]:** this is Arm gralloc (ION, `/dev/sunxi_drm_heap`, AFBC).
- **No property or sysfs reads [C].** The only files it reads are `/proc/cpuinfo`, `/proc/%d/cmdline`, `/dev/urandom`, `/dev/sunxi_drm_heap` and `/data/data/com.mali.testjava/.mali_config`.
- **Shader compiler [C]:** an embedded LLVM-based compiler.

## 4. Knobs
- **Configuration [C]:** env vars only, through the cdbg module (`environ`), plus `.mali_config`.
- **Variables [C]:** MALI_CONFIG, MALI_INSTANCE, MALI_SCHED_RT_THREAD_PRIORITY, MALI_PREROTATE, MALI_TIMELINE_*, MALI_HWC_DUMP_*, MALI_GPUPERF_PERIOD, MALI_REPORT_MEM_USAGE*, MALI_SAVE_FRAMES_TO_FILE*, MALI_GLES_WINDUMP, MALI_CDBG_PERMISSIONS and AS_SECURE_LOG_FILE.
- **Performance relevance [I]:** only MALI_SCHED_RT_THREAD_PRIORITY and possibly MALI_PREROTATE matter for performance, and env vars are hard to inject into zygote apps.

## 5. Feasibility
- **r38p2 (UK 11.35) [I]:** every ioctl the blob uses exists, including JIT_INIT `_11_5` and 40-byte JIT info. **No blob changes are needed.** Legacy HWCNT_ENABLE may be missing, but it is only used for instrumentation.
- **r47p0 (UK 11.42) [I]:** two things break:
  - JIT_INIT 0x4010800E is gone; the kernel only accepts 0x4018800E with `phys_pages`.
  - JIT_ALLOC info grows from 40 to 48 bytes.
- **Patching the blob [I]:** impractical. The JIT_INIT wrapper's stack frame is tight, and the JIT info layout is spread through the GLES code.
- **LD_PRELOAD/patchelf ioctl shim [I]:** feasible, but it has to reach every GL process (zygote and SurfaceFlinger), cope with SELinux, and adds per-submit overhead.
- **Safest route: handle it in the kernel.** Use r38p2 plus backported CVE fixes, or r47p0 plus an in-kernel compat path (the `_11_5` JIT_INIT case, and JIT info sized by `api_version`). The blob and gralloc stay untouched.
- **Loading:** rmmod/insmod before SurfaceFlinger starts. Any flash needs the user's confirmation first.

# Kernel

## What we have [C] (2026-11-30, from `backup/partitions/boot_a.img`)
- **Version:** `Linux 5.4.99-00038-g9f5dc799f78d-dirty`, built by `hotack@dell-PowerEdge-R750` with Linaro GCC 5.3 (2016), 32-bit ARM.
  - 5.4.99 dates from Feb 2021.
  - The 5.4 LTS line kept getting fixes until its end of life (about 200 more point releases [I]). This kernel has **none of those**, except anything the vendor backported (unknown).
- **Format:** boot header v3. The kernel is an **uncompressed** ARM Image (21.9 MB), at page 1 of boot_a.
- **Embedded build config** (IKCONFIG): saved as `device-audit/kernel-5.4.99-00038.config` (5,318 lines). Also readable on the device via `/proc/config.gz`.
- **Embedded kernel headers** (IKHEADERS, xz tar, 8,239 files), including Allwinner-specific headers.
- Extracted files are in WSL `~/ota-work/kernel-old/` (`kernel.zImage` = raw Image, `Image` = headers tar, `kernel.config`). Extractor: `device-audit/kernel_extract.py`.
- Config highlights:
  - `MODULES=y`, `MODVERSIONS=y`, **`MODULE_SIG` not set** (unsigned modules load)
  - `KALLSYMS_ALL=y`, `FTRACE=y`, `BPF_SYSCALL=y`
  - `STACKPROTECTOR_STRONG`, `STRICT_KERNEL_RWX`, `HARDENED_USERCOPY`
  - `SECURITY_SELINUX_DEVELOP=y` (lets the bootloader set permissive)
  - `ARCH_SUN50IW12P1`
- The new OTA kernel is `5.4.99-00046` (8 vendor commits on the same base).

## What is and isn't possible
| Goal | Feasible? | How |
|---|---|---|
| Read and understand kernel code | Yes, per function | Ghidra/IDA with kallsyms-recovered symbol names (vmlinux-to-elf) |
| "Decompile to C and rebuild" | **No** | Decompiler output isn't compilable source; millions of lines; vendor drivers have no source |
| Build our own **modules** for the stock kernel | **Yes** | Exact config + headers are embedded; symbol CRCs come from the kernel/existing `.ko` files; no module signing. Needs a cross GCC close to Linaro 5.3 for ABI safety [I] |
| Hot-patch specific kernel bugs | Possible, per bug, effortful | A module that redirects a vulnerable function via ftrace/kprobes (no LIVEPATCH in config) |
| Fully patched kernel | Only with source | Upstream 5.4.y LTS + the Allwinner sun50iw12 BSP for 5.4. Sources: a GPL request to Magcubic/Hotack, or a public Allwinner H713 SDK (to research); well0nez/shift run mainline 6.x on H713 |
| Loading modules | Needs real root (CAP_SYS_MODULE) | The `wifi` su lacks full caps [I]. Magisk root or a custom boot is required |

## Source availability research (2026-11-30) [S]
- **The vendor 5.4 BSP for sun50iw12 / H713 / TV303 is not public.** No GitHub tree, leaked SDK or Allwinner portal download was found. The mainline projects explicitly say they use "no vendor source code". The only route to the exact 5.4 source is a GPL request, which the user has chosen to skip for now.
- **Mainline Linux 6.18 LTS with full H713 support exists, under GPL-2.0:**
  - [well0nez/allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) (STATUS snapshot 2026-10-23; forks: YuujiLab, minpeter)
  - [cstenger/allwinner-h713-mainline](https://github.com/cstenger/allwinner-h713-mainline) (6.18.38, arm64 + cedrus video decoding, 2026-07)
  - Working on verified boards (HY310, HY300PRO-G-EU, L018 per the 2026-10 snapshot; own-os.md lists HY310, HY200-QZ713DF-A1, L018 at HEAD efc7719 2026-11-23, which is newer):
    - display/MIPS projector pipeline, ARM-MIPS IPC
    - keystone (SC7A20 tilt sensor), focus motor
    - AIC8800 Wi-Fi, Bluetooth, IR, HDMI-in (with HDCP)
    - HDMI audio, Panfrost GPU, HW video decode (H.264/HEVC/VP8/VP9)
  - Vendor blobs (MIPS, display, Wi-Fi firmware) are taken from the user's own dump.
  - **Linux only** (Debian 13, Kodi/labwc/Firefox). Installing it replaces Android. Recovery: FEL, eMMC exposed as USB drive, byte-exact restore from dump.
  - **H716/H716M/HY450 is not on their lists.** A new board starts with `h713-install identify` → issue → read-only `h713-probe` → a test image → "verified".
- Implications:
  - A security-patched kernel **under Android** is not realistic without vendor source. The Android vendor HALs/modules are tied to the 5.4 BSP.
  - A patched modern kernel is realistic **if we leave Android for Linux** (mainline route).
  - Under Android: hot-patch modules for specific high-severity CVEs only.
- **To check on our unit:** the tilt-sensor chip (SC7A20 like theirs, or something else behind `prj343x`?), the panel/project ID, and DRAM params from boot0.

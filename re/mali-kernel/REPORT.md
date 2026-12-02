# Stock mali_kbase.ko r20p0 (HY450): offline reverse engineering, 2026-12-01

[C] = confirmed, [I] = inferred.

Raw outputs in this folder: `03_glue_annot.txt`, `04_*.txt`, `cve_*.txt`, `09_full_annot.txt`, `12_crc.txt`, `10_rc.txt`, `11_rc2.txt`, `annot.py`. Web route research is in `ROUTES.md`.

## 1. Vendor changes
- **Build path [C]:** `H713_SDK_V1.3_NEW/longan/.../modules/gpu/mali-bifrost`.
- **Glue code [C]** at 0x282c4–0x294c0:
  - `sunxi_platform_init/term`
  - pm callbacks: power_on/off only
  - `sunxi_protected_ops`: bit 0 at physical 0x04800054
  - `sunxi_chang_freq_safe`, `sunxi_dvfs_target`, `sunxi_is_support_dvfs`
  - sysfs `scenectrl/command`
  - debugfs `sunxi_gpu/{write,dump}`
- **Hooks [C]:**
  - devfreq init is skipped when `dvfs_status=0`.
  - `kbase_devfreq_target` calls `sunxi_dvfs_target`.
  - The SID selects the OPP prop-name.
  - The power model coefficients come from the SoC bin.

## 2. CVE backports: none
| CVE | Status | Evidence |
|---|---|---|
| 2021-28663 | Not fixed [C] | `kbase_mem_alias` only does `refcount_inc`; no gpu_mapped accounting |
| 2021-28664 | Not fixed [C] | FOLL_WRITE comes from GPU_WR only (`ubfx #2,#1` @19fb4) |
| 2022-22706 | Not fixed [C] | Same pattern in `kbase_jd_user_buf_pin_pages` |
| 2022-38181 | Not fixed [C] | `flags_change` has no NO_USER_FREE/JIT check |
| 2022-36449, 2022-46395 | Not fixed [I] | No `kernel_mappings` counter |
| 2023-26083 | Not fixed [C] | Timeline serialises the kctx kernel pointer; `/dev/mali0` is 0666 |
| 2023-4211 | Not fixed [C] | `process_mm` is set in `kbase_context_mmap`, not at context creation |
| 2021-29256 | Unclear | — |
| 2023-6241 | Unclear, likely N/A | — |

## 3. Glue spec
**DT properties read [C]:**
- `gpu_idle` (only used in dump), `dvfs_status`, `independent_power` (absent, so 0)
- clocks 0/1/2: parent, mali, bus
- resets; `gpu-supply` (`gpu`, `shadercores`); `operating-points-v2`; `system-coherency`
- `ipa_dvfs` coefficients

**Clocks [C]:**
- Sets the rate on parent and mali, then `clk_set_parent(mali, parent)`.
- The OPPs are PLL divided by 1–4: 600/300/200/150 and 700/348/232/174 [I].

**OPP bin [C]:**
- prop-name = `0x%08x` of `(SID[0]&0xffff) | ((SID[0x30]>>4&0xf)<<16)`.
- Only 960 mV entries are usable, so A bins max out at 600 MHz and B bins at 700 MHz [I].

**Voltage [C]:** a fixed 0.96 V `vdd-sys`. The regulator is only driven when `independent_power` is set, which it isn't.

**Reset and power [C]:** reset deassert; genpd `pd_gpu`; runtime PM with 100 ms autosuspend.

**Frequency at probe [C]:**
- Uses `dev_pm_opp_find_freq_floor(ULONG_MAX)`, i.e. the **highest available OPP** (600 or 700 MHz by bin). The fallback is 600 MHz.
- With `dvfs_status=0` there is no devfreq, IPA, cooling device or thermal throttling of the GPU. It stays fixed at max.

**Runtime frequency changes (root) [C]:**
- `scenectrl/command`: 1 re-applies max and blocks devfreq; 0 clears.
- debugfs `sunxi_gpu/write`: `frequency:<MHz>;` sets the `clk_mali` rate. It is **not OPP-validated**, and voltage is ignored.
- `dump` shows the current state.

## 4. Knobs
**Present [C]:**
- `power_policy` (coarse_demand/always_on), `core_mask`
- `js_timeouts`, `js_scheduling_period`, `js_ctx_scheduling_mode`
- `soft_job_timeout`, `reset_timeout`, `pm_poweroff`, `dvfs_period`, `gpuinfo`
- `mem_pool_size/max_size`, `lp_mem_pool_*`
- debugfs `quirks_*`, `serialize_jobs`, `mali.timeline`, ...

**Useful [I]:**
- `power_policy`: `always_on` for latency, `coarse_demand` (the default) to save power.
- `pm_poweroff` tick length.
- Leave `core_mask` and the `js_*` values at their defaults.

## 5. Loading and replacing
- **Unload support [C]:** the module can be unloaded (`cleanup_module`, `CONFIG_MODULE_UNLOAD=y`). No other module imports its exports.
- **What holds `/dev/mali0` [C/I]:** surfaceflinger, bootanim and every GL app (via the blob), which blocks rmmod.
- **Boot order:** post-fs insmod → late-fs early_hal (tvserver: does it open mali0? unknown) → post-fs-data (Magisk) → `on boot`: hal (gralloc/HWC) and core (surfaceflinger).
- **Feasible [I]:** rmmod + insmod in post-fs-data, run synchronously. Alternatively, replace `/vendor/lib/modules/mali_kbase.ko` via a Magisk overlay or our OTA. That is cleanest, because it then loads at post-fs.

## 6. Build compatibility
**Kernel and modules [C]:**
- vermagic: `5.4.99-00047-g6e7b40416978-dirty SMP preempt mod_unload modversions ARMv7 p2v8`
- compiler: Linaro GCC 5.3.1; MODULE_SIG off
- all 290 imported CRCs match vmlinux

**Exports present [C]:**
- dma_fence, sync_file, dma_buf, devfreq/cooling, opp set_regulators/prop_name
- vmf_insert_pfn_prot, get_user_pages_remote, kthread_worker
- `__arm_smccc_smc`, iommu
- `sunxi_get_soc_bin`, `sunxi_get_module_param_from_sid`

**Exports absent [C]:** `pin_user_pages*`, `arm_smccc_1_1_get_conduit`, `mmu_notifier_register`, `memory_group_manager_get`. A newer kbase needs the gup paths for kernels older than 5.6, plus the built-in MGM/PMA/arbiter stubs.

**Config set [C]:** SYNC_FILE, SW_SYNC, DMA_SHARED_BUFFER, PM_DEVFREQ, DEVFREQ_THERMAL, GOV_SIMPLE_ONDEMAND/USERSPACE, PM_OPP, THERMAL, REGULATOR, COMMON_CLK, RESET_CONTROLLER, PM_GENERIC_DOMAINS, ION, IOMMU_SUPPORT, DEBUG_FS, HIGHMEM.

**Config not set [C]:** ARM_LPAE, DEVFREQ_GOV_PERFORMANCE.

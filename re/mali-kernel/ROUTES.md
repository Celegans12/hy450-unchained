# Mali kbase: routes to a patched kernel driver (web research, 2026-12-01)

## Ready-made backports
**None are public.**
- The Amlogic android-tv r32p1 branch has no security commits.
- The Nest mirror carries r32p1, r37p0, r38p1, **r38p2**, r42p0, **r43p0**, r44p0/p1 and r47p0, but its history is opaque "Copybara import" commits.
- Pixel `google-modules/gpu` (Valhall CSF) is the best source of isolated patch text.
- No backports were found in MediaTek, Samsung, LineageOS or ChromeOS kernels.

## Fix sources
| CVE | Fixed in | Fix / effort |
|---|---|---|
| 2021-28663 | r29p0 | in the r28→r29 diff |
| 2021-28664 | r30p0 | write flag in `kbase_mem_from_user_buffer`, ~5 lines, easy |
| 2021-29256 | r30p0 | in the r29→r30 diff |
| 2022-22706 | r36p0 | google-modules/gpu 5381ff7b, ~50 lines, easy |
| 2022-36449 | r38p1 | userbuf CPU-mapping fix, medium |
| 2022-38181 | r40p0 | 2-line `KBASE_REG_NO_USER_FREE` check in flags_change and commit, very easy |
| 2022-46395 | r42p0 | race fixed implicitly; dig it out of the r41→r42 diff, hard |
| 2023-26083 | r43p0 | info leak; from the diff, medium |
| 2023-4211 | r43p0 | google-modules/gpu 35feb9b, about +32/−75, medium |
| 2023-6241 | — | only r11–r25 are affected, so r20p0 yes; r32+ no |

**r38p2 still needs 4 fixes:** 38181, 46395, 26083 and 4211. r20p0 would need all 10.

## Building r38p2 for 5.4 / ARMv7
**Prerequisites:**
- Kconfig and Kbuild have no ARM64/64BIT/LPAE dependency.
- The kernel needs DMA_SHARED_BUFFER, PM_DEVFREQ, DEVFREQ_THERMAL, DEVFREQ_GOV_SIMPLE_ONDEMAND, FW_LOADER, and GPU_TRACEPOINTS (Android).

**Known 32-bit fix:** add `FMODE_UNSIGNED_OFFSET` in `kbase_open` (ChromeOS linux-mtk abb2baf1).

**Track record:** no public armv7-kernel builds of r32 or newer. Our device proves r20p0 works on 32-bit.

## Sunxi glue
None is public. Either rebuild it from the stock module's symbols, or use kbase's generic devicetree platform. The power domain matters.

## Panfrost on 5.4
- No backport exists. Bifrost needs kernel 5.10+.
- H616 support landed in 2025.
- It would take weeks, and Mesa/gralloc/HWC on Android would be a separate project.
- The closed blob can't use it.

## GPU frequency
- Mainline H616 has no GPU OPP table, so no DVFS.
- H616 DVFS caused hangs while the PLL changed. The fix (2025-02, 6.14 stable) reparents the GPU to GPU1 (~400 MHz) during the change.
- No sources found for a 700 MHz vendor clock, either way.

## Recommendation
Use Nest **r38p2 + 4 fixes + FMODE_UNSIGNED_OFFSET + rebuilt sunxi glue**, built out-of-tree. Estimated effort is 2–4 weeks.

The fallback is to patch r20p0 in place (10 fixes, 4–8 weeks).

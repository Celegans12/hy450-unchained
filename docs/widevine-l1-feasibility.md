# Widevine L1 on the HY450 (H713): feasibility

Started 2026-12-06 at the user's request: an evidence-based look at native L1 before ruling it out. Rules for this
work: no eFuse writes, no overwriting of device credentials (secure storage at eMMC 0x600000, RPMB key), no foreign
trusted firmware, no keyboxes or credentials taken from other devices.

Evidence marks: [C] confirmed on this unit or in its firmware, [R] reported by a source, [I] inferred.

## 1. The chip on this unit

- Allwinner **H713 = sun50iw12p1**; the stock device tree's compatible is `allwinner,tv303` + `arm,sun50iw12p1` [C]
  (the TV303 "smart screen" processor family). SID word 0 = **0x03400040** (chip id 0x0040), speed bin 0xa [C].
- 4x Cortex-A53 r0p4 with the ARMv8 crypto extensions (aes, pmull, sha1, sha2) [C].
- The H726 (sold under this name by a reseller for our board) is a **different family, sun50iw15p1** [C: stock H726
  device tree `re/newdrivers/gpu/dt_h726apr.dts`].

## 2. What the stock firmware of this unit contains (security/DRM inventory)

| Layer | Present on this unit | Evidence |
|---|---|---|
| Secure boot | **off**: toc0/toc1 placeholders, SID secure bit 0 | [C] firmware-deep-dive.md |
| BL31 | ATF v1.0 debug build, SMC dispatcher incl. an efuse-burn SMC | [C] re/secure/REPORT.md |
| TEE | **OP-TEE 3.7** (c4db8563, 2023-11-17), ARMv7, 1 MB carve-out at 0x48600000, REE-FS secure storage on /data | [C] |
| TAs | only Gatekeeper (2233b43b, 326 KB) and Keymaster (663d017b, 1.6 MB) | [C] |
| TA loading | dynamic REE-FS TAs are supported by OP-TEE, but **only signed with the vendor key** (RSA-2048 modulus c182f40b..., not OP-TEE's public default key) | [C] out_takey_vs_default.txt |
| PTAs | sunxi_utils (efuse read, RPMB key burn, keybox storage), sunxi_kl_helper (key ladder), secstor_ta_mgmt | [C] |
| Keybox framework | secure storage key table knows the items **"widevine"**, ec_key/rsa_key + certs, hdcpkey; keybox decrypt with the hardware SSK/RSSK (`sunxi_keybox_data_decrypt`, `sunxi_aes_decrypt_with_hardware_ssk`) | [C] strings in OP-TEE |
| Protected memory | OP-TEE configures the memory controller's secure regions (`sunxi_smc_config`, `generate_smc_mem_map`, "sec mem [n](drm) addr/size") and exposes `tee_entry_get_drm_info` | [C] strings |
| DRM heap | kernel `CONFIG_SUNXI_DRM_HEAP=y` (dma_heap "sunxi_drm_heap" with its own gen_pool), `/dev/sunxi_drm_heap`; the stock gralloc uses it | [C] kernel config, vmlinux data |
| DRM region in the device tree | **none**: reserved-memory holds bl31, optee, mipsloader, decd, cpu_comm, framebuf only | [C] dt_h713may.dts |
| Secure decoders | media_codecs.xml lists `OMX.allwinner.*.secure` variants | [C] |
| Widevine | **L3** (software); no liboemcrypto, no Widevine TA, no keybox in secure storage (HDCP 1.4/2.2 keys, serial, factory JSON only) | [C] 2026-12-01/02 |

**Reading:** the H713 BSP is built for an L1-style design (secure memory regions for DRM, a DRM heap, secure decoder
entries, a keybox slot named "widevine", a hardware key ladder and hardware-derived storage keys). On this unit the
pieces that make it L1 are missing: the Widevine/OEMCrypto TA, a provisioned keybox (or Provisioning 4 device keys),
a configured DRM memory region, and secure boot.

## 3. Related chips and the H736/H626 premise (web, 2026-12-06)

- No public Allwinner datasheet or product page for the H713/TV303 lists security features; TV303 and H713 are
  very likely the same die [R/I]. TF-A's sun50i_h616 platform (H616/H313/H700/T507) notes the H616 has no secure
  SRAM, so BL31 runs from DRAM [C tf-a docs]; the H713 is H616-derived [R].
- **H736 / H626 with "Widevine L1 Provisioning 4": no primary source found** (Allwinner, partner or SDK note, in
  English or Chinese). H626 boxes (X96 Lite, Android 14) ship without DRM certificates [R androidpctv 2026-09]; H736
  appears only in a box maker's chip list. The premise is unverified, so no architecture comparison against an
  L1-certified Allwinner part is possible from public data.
- Only older Allwinner L1 data point: Zidoo H6 Pro (~2018) "Widevine L1 licensed" [R]. Box makers claim L1 on
  H313/H616/H618 without model details [R].

## 4. Secure video path on the H713

- **Present in this unit's firmware [C]:** OP-TEE programs secure DRAM regions through Allwinner's memory
  controller ("SMC" regions incl. a "drm" type, `generate_smc_mem_map`), a DRM dma-heap exists in the stock kernel,
  secure decoder entries exist, a hardware key ladder PTA exists. This is more than public sources show (the web
  found no public evidence of any sunxi SVP).
- **Not proven [I]:** that the Cedar video engine and the display path can actually read decoded frames from a
  secure region while the normal world cannot (the test of a real secure video path). On this unit the DRM region is
  not even configured (no DT region), so it has never run. Proving it needs the vendor OEMCrypto/secure decoder
  stack or our own secure-world code - which cannot be loaded (TA key is the vendor's).

## 5. BSPs, TA loading, firmware inventory

- No public Allwinner BSP contains liboemcrypto / an OEMCrypto TA [C absence]. Allwinner's H618 SDK does have
  "Keybox Secure Storage" (keys burned with DragonSN, listed in `keybox_list` e.g. hdcpkey, **widevine**, read by
  TAs via `utee_sunxi_keybox`) [C kickpi docs 2024-25] - matching the "widevine" slot in our OP-TEE. So the L1
  plumbing is Allwinner SDK code; the OEMCrypto TA itself is OEM-only (as on Rockchip, where the SoC vendor ships
  a prebuilt L1 liboemcrypto + TA) [I].
- Dynamic TAs: supported, vendor-key signed only [C]. The firmware inventory of this unit is complete for what it
  ships (boot package + vendor partitions examined 2026-12-01/02); nothing dormant (no TA binary, no library).

## 6. Provisioning and certification

- Widevine needs a licence agreement with Google (no fee) [C developers.google.com/widevine]. Provisioning 4.0
  (OEMCrypto v18+): per-chip UDS / DICE boot certificate chain; the OEM registers a System ID per model and uploads
  each device's public key (CSR) in the factory; Google's server only certifies registered keys; unprovisioned
  devices report systemId 2147483647 [R ArmSoM 2026-10, C AOSP RemoteProvisioner source].
- So Prov 4 replaces key injection with factory key registration - it does not remove the factory/OEM step [I strong].
  There is no route for an end user to register their own device [I strong].
- Certification is a further layer: Netflix / Google TV approval on top of L1. No certified H713/H723/H736/H626
  device found [R].
- Secure boot is a precondition in practice (an L1 TEE must not be replaceable); on this unit that means burning the
  ROTPK + secure-boot fuses - irreversible, excluded by the rules of this work.

## 7. Verdict, by layer

| Layer | Status for this HY450 | Blocks L1? |
|---|---|---|
| Hardware | TrustZone, OP-TEE, DRAM secure regions for DRM, key ladder, hardware storage keys, Cedar with secure decoder entries; real secure decode+display path unproven | Unknown, plausible |
| Firmware | No OEMCrypto TA, no secure decoder stack in use, no DRM region configured; TAs load only with the vendor key | Yes - only Allwinner/Magcubic can supply a loadable TA |
| Provisioning | Needs Widevine licence + System ID + factory-registered device key (Prov 4) or keybox (Prov 2/3) | Yes - OEM-only |
| Secure boot | Off; enabling it burns eFuses | Yes - excluded (irreversible) |
| Certification | Netflix / Google TV certification on top | Yes for HD streaming |

**Conclusion:** the silicon does not rule L1 out - the firmware even carries Allwinner's L1 plumbing. What blocks
it is firmware that only the vendor can sign, per-device provisioning that only a licensed OEM can do, and secure
boot that would need irreversible fuses. Legitimate path: ask Magcubic (or Allwinner through Magcubic) whether an
L1-provisioned firmware for this model exists or is planned. For our own ROM: software Widevine L3 remains possible.

Sources: re/secure/REPORT.md and str_boot_package_optee.txt (this unit), device-audit/kernel-5.4.99-00038.config,
re/newdrivers/gpu/dt_h713may.dts / dt_h726apr.dts; web: developers.google.com/widevine/drm/overview,
android.googlesource.com RemoteProvisioner WidevineProvisioner.java, android-developers.googleblog.com 2022-03 RKP,
blog.armsom.org/articles/272-rockchip-android-widevine-l1 (2026-10-30), kickpi H618 keybox docs, tf-a docs
plat/allwinner, androidpctv H626/H728/HY300/HY350 reviews, cnx-software TV303 (2023-01-27).

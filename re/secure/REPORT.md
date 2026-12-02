# Secure world and the AR100 standby firmware: offline RE, 2026-12-01

[C] = confirmed, [I] = inferred.

Files in this folder:
- Scripts: s1–s13.sh and the Python helpers.
- Disassemblies: bl31.dis, arm_svc_handlers.txt, kern_sunxi_smc.dis, kern_sunxi_efuse.dis.
- Outputs: out_*.txt.
- Key material: only the TA-verification public modulus (ta_pubkey_modulus.bin).

## 1. BL31 (ARM Trusted Firmware)

**Build [C]**
- AArch64 at 0x48000000, "v1.0(debug):f6fd0d6" from 2024-05-22.
- It is an Allwinner fork of ATF **v1.0 (2014)**, and a debug build.
- Feb and July are byte-identical.
- It also contains efex/USB burn code (including a "force erase key" command), an efuse key burner and the SCP loader.

**SMC calls (dispatcher at 0x48001c2c) [C]**

| SMC | Function |
|---|---|
| 0x8000ff00, ff01, ff03 | info |
| ff04 | run normal-world OS |
| ff05 | secure readl |
| ff06 | secure writel |
| ff10–ff14 | unidentified |
| fe00 | efuse read |
| **fe01** | **efuse burn** |
| fe03 | probe |
| 0x80000020–64, 0x80000095 | AR100 standby messages |

- Every SMC also has a 0xC000 alias.
- **The dispatcher ignores the caller's security state.**

**Whitelists [C]**
- ff05 read is limited to:
  - the SID chip-ID area (0x03006200, 0x40 bytes)
  - the secure bit at 0x030060a0
  - 0x03006140 and 0x03002020
  - **0x030062e4, 0x80 bytes**, which overlaps the efuse location of the HDCP key "hdcppkf" [I]
- ff06 write is limited to 0x03002020.
- fe00 can read chipid and rotpk. ssk, rssk and hdcppkf are not readable.
- **fe01 burns any key**, refusing only keys that are already burned.

**Reachability**
- `/dev/sunxi_smc` is 0666, but SELinux restricts it to mediaserver. Its one ioctl, 0x5601, reads up to 10 whitelisted words [C].
- The kernel's `sid_efuse` has ioctl 0x5601 (read) and **0x5602 (burn)**. It has no ueventd or SELinux entry, so it is root-only [I].

**TF-A advisories [I]**
- Apply: TFV-2 (CVE-2017-7564), TFV-5 (CVE-2017-15031), TFV-8 (CVE-2018-19440).
- Impact is low on a single-owner device.

## 2. OP-TEE

**Build [C]**
- Version 3.7, "c4db8563, Fri Nov 17 2023", built with Linaro GCC 5.3.
- ARMv7 at 0x48600000 in a 1 MB carve-out.
- Debug logging is on; no pager [I]; no core ASLR [I].

**PTAs [C]**
- Test PTAs (interrupt_tests, invoke_tests, fs_htree) are present.
- secstor_ta_mgmt.
- sunxi_utils: efuse read, **RPMB key burn**, keybox storage (hdcpkeyV22, rsa_key/cert, dm_crypt_key).
- sunxi_kl_helper.

**TA signing key [C]: not the public test key.**
- TAs are "HSTO" signed ELFs (RSA-2048, PKCS#1 v1.5, SHA-256).
- The verifying modulus sits in the OP-TEE binary at 0x3b2e6 and starts c182f40b.
- OP-TEE 3.7's public `default_ta.pem` starts a65a18ad, so it does not match.
- Conclusion: **no TA-loading hole.**

**Secure storage**
- Backend is the REE filesystem via tee-supplicant on /data, not RPMB [C].
- The HUK comes from the platform hook (likely the SSK) [I].

**CVEs:** not verified. 3.7 is probably affected by CVE-2022-46152 and CVE-2023-41325 [I].

## 3. TAs
- Gatekeeper `2233b43b`: 326 KB, AOSP-based [C].
- Keymaster `663d017b`: 1.6 MB, AOSP-based with BoringSSL [C].
- Both are identical across Feb, May and July [C].
- Attestation code is present, but no keys are provisioned [I].

## 4. AR100 / SCP (standby co-processor)

**Build [C]**
- OpenRISC or1k, big-endian; the package stores it word-swapped.
- July: "projector-tv303-android11-v1.3-3-g293ff69", "TV-303 ARISC 00.00.00.09 Jul 31 2025".
- Feb: v1.3-2-g95066c8.

**Jobs [C]**
- standby, DRAM self-refresh (with a CRC check on resume), watchdog
- CPU/system power, including "fake poweroff req"
- wake-source management
- **NEC-only IR decoding**
- power key (PL4)
- HDMI-CEC wake
- LEDs: red on PL0, blue on PL1
- **HDMI EDID and hotplug**
- debug UART on PL10/PL11, disabled
- All rails are switched by PL6. No thermal code [I].

**IR wake codes [C]**
- Read from DT `cir_param` (PL9): `count` pairs of `ir_power_key_codeN` and `ir_addr_codeN`, de-duplicated into a table of **at most 64**.
- The July package DTB has 19 pairs. pkg_dtb0 has 21 (it adds 0x21/0x7788 and 0x14/0x3412).

**What "off" is [I]**
- It is **"fake poweroff"**: power_down=0 and there is no PMIC.
- The CPUs and DRAM are down, while the AR100 keeps watching IR, CEC, the power key and the RTC. Waking means a cold boot.
- Estimated draw is about 0.3–1 W (not measured).

**Feb → July:** about 500 code bytes changed, logic unclear. Everything else is a data shift and version strings.

**Second remote wake:** possible without a binary patch.
- Add pairs to `cir_param` and raise `count`, up to 64.
- NEC protocol only.
- The AR100 probably reads the boot-package DTB [I], which means reflashing the package dtb item with a recomputed add_sum. Medium risk.

## 5. Opportunities
1. No TA-loading hole. No action needed.
2. Second-remote wake codes via the boot-package DTB. Do this only with UART or FEL ready.
3. A real low-power off isn't possible in firmware. Use a switched outlet.
4. `/dev/sunxi_smc` → 0660. Low value.

## Do not touch
- **One-way burns:** SMC fe01 and `sid_efuse` ioctl 0x5602 (efuse burn, permanent).
- **Secure boot:** ff06, burn_secure_mode, toc0.
- **OP-TEE:** the RPMB key burn, and the TEE storage, keybox and dm_crypt_key.
- **Firmware swaps:** replacing BL31, OP-TEE or the SCP. The SCP also handles HDMI EDID and hotplug.

# Glossary

The words that keep showing up in this repo, in plain language.

| Term | What it means here |
|---|---|
| **A/B slots** | The firmware keeps two copies of the system partitions (slot A and slot B) so an update can be written to the inactive one. On this device slot B isn't fully populated, so switching to it by hand can leave you with nothing to boot. |
| **ABI** | The instruction set an app's native code is built for. Here: `armeabi-v7a` (32-bit) or `arm64-v8a` (64-bit). |
| **adb** | Android Debug Bridge, the command-line tool for talking to an Android device over the network or USB. |
| **AOSP** | Android Open Source Project: Android without Google's licensed apps and services. |
| **BADBOX 2.0** | A botnet of cheap Android devices that come with malware pre-installed, used for ad fraud and residential proxies. |
| **Blob** | A closed-source binary, here mostly Arm's Mali GPU userspace driver (`libGLES_mali.so`). |
| **boot0 / BROM** | The first code the Allwinner chip runs: BROM is burned into the chip, boot0 is the first loader on the eMMC. |
| **CDD** | Android's Compatibility Definition Document: the rules a device must follow to call itself "Android compatible". |
| **CVE** | A public ID for a security bug. "CVE backport" means fixing an old driver with the patch from a newer one. |
| **DTB / device tree** | A file that tells the Linux kernel what hardware a board has and how it's wired. |
| **eMMC** | The soldered-on flash chip that holds everything: bootloader, firmware, your apps, and the unit's own keys. |
| **env_a / env_b** | Small partitions with U-Boot's settings, one per slot. They're checksummed; editing them by hand breaks booting. |
| **FCM** | Framework Compatibility Matrix: what versions of hardware interfaces an Android release accepts. Android 17 is FCM level 202604. |
| **FEL** | A USB recovery mode in the Allwinner boot ROM. It can load and run code straight into RAM, so you can test a kernel without touching the eMMC. |
| **gralloc / mapper** | Android's graphics memory allocator. The *mapper* is the part apps use to access buffers; Android 17 wants the new "mapper 5" (stable-C) version. |
| **H713 / H716 / H716M** | Allwinner's projector chip. The package says H716, sellers say H716M, Linux calls it sun50iw12p1. Same thing. |
| **HDCP keys** | Per-unit copy-protection keys stored on the eMMC. Lose them and HDMI content protection stops working. Nobody can give them back. |
| **IMAGEWTY** | Allwinner's firmware image format, the one PhoenixSuit-style tools flash. |
| **kbase** | Arm's Mali GPU kernel driver. Versions are named r20p0, r38p2, r47p0 (Arm) or g15p0, g29p1 (the newer naming). |
| **Magisk** | The usual tool for rooting Android. Its modules change the system without modifying the partitions themselves. |
| **Mainline** | The official Linux kernel from kernel.org, as opposed to the vendor's own old fork. |
| **Mesa / Panfrost** | The open-source graphics stack and its open driver for Mali GPUs. |
| **OPP** | Operating Performance Point: a frequency plus the voltage it needs. |
| **OTA** | Over-The-Air update package. Ours are signed with our own key; the stock ones were signed with Google's public test key. |
| **Polariser** | The film on the glass in front of the LCD. It absorbs half the light, gets hot, and is what burns. |
| **Residential proxy** | A service that rents out other people's home internet connections. Cheap TV boxes are a favourite source. |
| **SELinux** | Android's mandatory access control. On the stock firmware it's in *permissive* mode: it logs what it would block and blocks nothing. |
| **Test keys** | The signing keys published in AOSP for development. Shipping with them means anyone can sign "system" software for your device. |
| **Trimmer** | A small adjustable resistor. The one on the LED driver board sets the LED current, which means brightness. |
| **UK version** | "User/Kernel" interface version of the Mali driver, e.g. 11.46. The userspace blob refuses a kernel driver whose minor version is lower than it expects. |
| **WSL** | Windows Subsystem for Linux, where we build the kernel and Android. |
| **zram / lmkd** | Compressed swap in RAM, and Android's low-memory killer. The two main tools for making Android live in 2 GB. |

# The HY450 guide

The raw research notebook lives in [`../docs/`](../docs/). It's complete, dated and honest, but it reads like
lab notes, because it is. This folder is the same knowledge rewritten so a person can actually follow it.

If you own one of these projectors and read only one page, read
**[Brightness and screen burn](brightness-and-screen-burn.md)**. It's the difference between a projector that
lasts and one that grows brown blotches in the middle of the picture.

## Start here

| Page | Read it if you want to know... |
|---|---|
| [FAQ](faq.md) | the short answers to the questions everyone asks first |
| [Brightness and screen burn](brightness-and-screen-burn.md) | why the picture gets burn spots and how the hole-and-trimmer trick prevents them |
| [Backup and recovery](backup-and-recovery.md) | how not to turn your projector into a doorstop |
| [Glossary](glossary.md) | what FEL, kbase, UK version, gralloc and friends mean |

## The hardware

| Page | What's in it |
|---|---|
| [Hardware](hardware.md) | SoC, clocks, memory, board, sensors, thermals, overclocking (spoiler: no) |
| [Cooling and fan](cooling-and-fan.md) | the stock blower, its datasheet, replacement options, cooling mods that work |
| [Wireless](wireless.md) | the AIC8800D80 Wi-Fi/Bluetooth chip and its drivers |

## Security and the stock firmware

| Page | What's in it |
|---|---|
| [Security findings](security-findings.md) | every hole we found, how bad it is, and what we did about it |
| [Malware and residential proxies](malware-and-residential-proxies.md) | how boxes like this get rented out as "home IPs", and how to check yours |
| [Defanging the stock firmware](defanging-stock-firmware.md) | our fixes on Android 11, from no-root to full custom OTA |
| [Root](root.md) | how we got root and what the options are |

## Firmware

| Page | What's in it |
|---|---|
| [Firmware internals](firmware-internals.md) | partitions, A/B slots, the boot chain, image formats, which firmware fits your board |
| [Custom OTA](custom-ota.md) | our own signing key, the vendor update we took apart, OTA v3 |
| [Community and variants](community-and-variants.md) | the sibling models, the 4PDA knowledge base, other open projects |
| [Tools](tools.md) | what we used and wrote, and how to run it |

## Kernel, GPU and the new OS

| Page | What's in it |
|---|---|
| [Reverse engineering](reverse-engineering.md) | rebuilding the vendor's kernel drivers from a binary with no source |
| [Stock kernel modules](stock-kernel-modules.md) | building modules for a kernel nobody published, and hy450fix.ko |
| [GPU drivers](gpu-drivers.md) | Mali r20p0 → r38p2 → r47p0/g29p1, the 64-bit driver hunt, Panfrost, gralloc |
| [Mainline Linux](mainline-linux.md) | Linux 6.18 LTS on the H713 and our HY450 board profile |
| [Android 17](android-17.md) | the plan, the build, why Android TV, why 64-bit on 2 GB |
| [Roadmap and dead ends](roadmap-and-dead-ends.md) | how we got here, and everything that didn't work |

## Ground rules

These keep coming up because they matter. Every page that touches the device repeats them.

1. Make a full eMMC backup before you change anything. It holds keys nobody can give back.
2. Never switch to the B slot by hand.
3. Never run `fastboot oem lock`.
4. Never hand-edit the `env_a` / `env_b` partitions.
5. Only flash images built for board `h716m-tuna_p3`.
6. Try new kernels over USB FEL in RAM first. The eMMC stays untouched until you decide otherwise.

#!/bin/bash
# Can the stock 32-bit U-Boot start an AArch64 kernel? Look for Allwinner's arm64 hand-off (SMC to BL31) + bootm image types.
cd <project>/re/bootloader/work/items
U=boot_package_u-boot.bin; M=boot_package_monitor.bin
echo "== u-boot strings"; strings -n 5 $U | grep -iE "arm64|aarch64|64-?bit|runnsos|run_os|svc_run|jump.*(kernel|64)|Image|booti|bootz|standalone|kernel_addr|Starting kernel|el2|switch" | sort -u | head -40
echo "== monitor (BL31) strings"; strings -n 5 $M | grep -iE "aarch|arm64|64|32|run|os|el[123]|spsr|nsos|smc|svc|version|built" | sort -u | head -40
echo "== monitor size/header"; ls -la $M; xxd -l 64 $M

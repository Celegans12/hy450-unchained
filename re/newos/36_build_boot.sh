#!/bin/bash
# Build the HY450 boot chain in the project's container: BL31, then U-Boot (hy450 base + host role, and our
# hy450test fragment that keeps the environment off the eMMC). Logs to ~/build/h713/mainline/build/log-*.
set -o pipefail
cd ~/build/h713
L=mainline/build; mkdir -p $L
echo "== bl31"; time podman exec -w /work h713-build bash -c 'BOARD=hy450 mainline/build/build.sh bl31' > $L/log-bl31.txt 2>&1; echo "rc=$?"; tail -4 $L/log-bl31.txt
echo "== u-boot hy450 + host"
time podman exec -w /work h713-build bash -c 'mainline/build/uboot-build.sh /work/mainline/build/uboot-hy450-host hy450 host' > $L/log-uboot-host.txt 2>&1; echo "rc=$?"; tail -6 $L/log-uboot-host.txt
ls -la mainline/build/out 2>/dev/null | head; ls mainline/build/uboot-hy450-host 2>/dev/null | grep -iE "spl|u-boot|sunxi" | head

#!/bin/bash
# Local facts for the "own kernel / own Android 14" decision.
C=<project>/mods/kernel/july.config
echo "== binder / arch"; grep -E "CONFIG_ANDROID_BINDER_IPC_32BIT|CONFIG_ARM64=|CONFIG_ARM=|CONFIG_CPU_V7=|CONFIG_ARM_LPAE|CONFIG_HIGHMEM=|CONFIG_VMSPLIT" $C
echo "== built-in vendor drivers (would need source for any new vendor kernel)"
grep -cE "^CONFIG_.*SUNXI.*=y" $C; grep -E "^CONFIG_(SUNXI|AW_|DISP|TV_|PRJ|DRM_SUN|VIDEO_SUN)[A-Z0-9_]*=y" $C | head -40
echo "== CPU"; grep -m2 -iE "cortex|cpu-arch|arm,cortex" ~/ota-work/dt/sunxi.dts 2>/dev/null | head -3
echo "== PC resources (WSL)"; nproc; free -g | head -2; df -h / | tail -1
echo "== mainline project state"
R=~/fwdl/repos/allwinner-h713-linux; (cd $R && git log -1 --format='%h %cd %s' 2>/dev/null); ls $R/boards
grep -iE "arm64|aarch64|android" $R/README.md | head -8
sed -n '1,60p' $R/STATUS.md 2>/dev/null | grep -iE "display|hdmi|keystone|gpu|panfrost|video|cedrus|audio|wifi|bt|ir|standby|works|missing" | head -30

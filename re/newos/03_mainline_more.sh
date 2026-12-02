#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux; cd $R
echo "== android mentions"; grep -rniE "android|glodroid|aosp" --include=*.md docs ROADMAP.md TODO.md AGENTS.md | grep -viE "stock android|vendor.?s android|the android|android's|restore" | head -30
echo "== ROADMAP"; sed -n '1,120p' ROADMAP.md
echo "== dead-ends"; sed -n '1,80p' docs/dead-ends.md
echo "== keystone subsystem"; ls docs/subsystems; grep -iE "warp|gpu|egl|gles|dma.?buf|plane|latency" docs/subsystems/keystone*.md 2>/dev/null | head -25
echo "== afbd/display"; grep -iE "plane|format|afbc|atomic|connector|mips|scaler|overlay" docs/subsystems/display*.md 2>/dev/null | head -25
echo "== known issues"; sed -n '1,60p' docs/known-issues.md
echo "== DRAM boot"; grep -rliE "dram|boot0|fel" docs/*.md | head; grep -iE "2 ?GiB|2048|1 ?GiB|dram size|LPDDR4|DDR4" docs/hardware.md | head

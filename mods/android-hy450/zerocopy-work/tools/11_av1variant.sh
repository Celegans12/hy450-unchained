#!/bin/bash
K=$(ls -td "$HOME"/build/h713/mainline/build/linux-6.18.38-*/ | head -n 1)
cd "$K/drivers/media/platform/verisilicon" || exit 1
grep -n -E 'hantro_variant|\.codec|fmts|postproc|late_postproc|double_buffer|legacy' sunxi_h713_av1_hw.c | head -n 40
echo "== variant struct flags in hantro.h"
grep -n -A40 '^struct hantro_variant {' hantro.h | grep -n -E 'unsigned|bool|int ' | head -n 30
echo "== dst sizes used"
grep -n -E 'sizeimage|plane_size|vb2_plane_size' sunxi_h713_av1_hw.c sunxi_h713_av1_gen.c | head
echo "== 0912"
ls <project>/mods/mainline-hy450/patches-av1/
head -n 30 <project>/mods/mainline-hy450/patches-av1/0912*

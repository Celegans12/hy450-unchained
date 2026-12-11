#!/bin/bash
# Read-only look at the H713 AV1 (hantro) source of the newest kernel tree.
K=$(ls -td "$HOME"/build/h713/mainline/build/linux-6.18.38-*/ | head -n 1)
echo "tree: $K"
cd "$K/drivers/media/platform/verisilicon" || exit 1
grep -n -E 'mv|aux|postproc|dst_luma|dst_chroma|get_dec_buf|ref_|dma_alloc|slot' sunxi_h713_av1_hw.c | head -n 100
echo "== gen.c"
grep -n -E 'mv_|_mv|motion|luma|chroma|ref.*addr|slot' sunxi_h713_av1_gen.c | head -n 80
echo "== sunxi_vpu_hw.c variant"
sed -n 60,140p sunxi_vpu_hw.c
echo "== needs_postproc"
sed -n 50,80p hantro_postproc.c

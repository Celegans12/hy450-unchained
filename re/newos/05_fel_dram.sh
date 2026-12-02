#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux; cd $R
echo "== hy450 mentions"; grep -rniE "hy450|2 ?GiB DRAM|2048 ?MiB|dram_size|DRAM size" --include=*.md --include=*.env --include=*.fex . 2>/dev/null | head -15
echo "== FEL in FLASHING"; grep -niE "fel|usb|uart|otg|cable|button|boot from usb|sd ?card|ram ?boot|fel boot" FLASHING.md | cut -c1-250 | head -30
echo "== dram in uboot docs"; grep -rniE "dram_para|dram para|boot0|dram profile|clk|size" docs/uboot/*.md | cut -c1-250 | head -20
echo "== board.env hy310"; cat boards/hy310/board.env 2>/dev/null | head -40

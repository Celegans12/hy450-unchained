cd <project>/re/bootloader/work
python3 -I ../boot0.py fw/boot0_sdcard.fex fw/boot0_nand.fex fw/feb_boot0.bin fw/fes1.fex > ../out_boot0.txt; cat ../out_boot0.txt
cmp fw/boot0_sdcard.fex fw/feb_boot0.bin | head; cmp -l fw/boot0_sdcard.fex fw/feb_boot0.bin | wc -l
xxd -l 0x400 fw/boot0_sdcard.fex

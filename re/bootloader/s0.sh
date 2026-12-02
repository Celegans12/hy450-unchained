set -x
ls -la ~/ota-work/current-bootloader/ ~/ota-work/dt/ | head -50
ls ~/ota-work/apctv/ | head -50
D=<project>/re/bootloader/work; mkdir -p $D; cd $D
python3 -I <project>/device-audit/awimg_list.py "<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img" > imglist.txt 2>&1
head -70 imglist.txt

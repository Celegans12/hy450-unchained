cd <project>/re/emmc
python3 -I a3_magic.py > a3_magic.txt 2>&1
binwalk -l 37748736 <project>/backup/emmc-head-2713MiB.img > a3_binwalk.txt 2>&1

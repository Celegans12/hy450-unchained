cd <project>/re/bootloader
python3 -I pic_annot.py ~/ota-work/apctv/ue_july ue_july.dis
wc -l ue_july.dis; grep -n "burn\|boot param\|calc sum\|read sum" ue_july.dis | head -60

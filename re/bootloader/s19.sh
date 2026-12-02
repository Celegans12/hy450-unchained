U=~/ota-work/apctv/ue_july
cd <project>/re/bootloader
r2 -q -e bin.cache=true -c 'iz~burn,boot param,calc sum,read sum,flash type,filepath_' $U > out_ue_strs_addr.txt 2>/dev/null
awk '{print $3}' out_ue_strs_addr.txt | grep ^0x > /tmp/ue_addrs.txt
{ echo "aa"; echo "aac"; echo "aar"; while read a; do echo "?e ==== $a"; echo "axt @ $a"; done < /tmp/ue_addrs.txt; } > /tmp/ue.r2
timeout 1200 r2 -q -e bin.cache=true -e scr.color=0 -i /tmp/ue.r2 $U > out_ue_xrefs.txt 2>/dev/null
paste <(cat out_ue_strs_addr.txt | head -80) /dev/null | cut -c1-160 | head -70
grep -v "^$" out_ue_xrefs.txt | head -80

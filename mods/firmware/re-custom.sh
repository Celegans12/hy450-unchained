UE=~/ota-work/tree/old/system/system/bin/update_engine
cmp -s $UE ~/ota-work/apctv/ue_july 2>/dev/null
# extract the July update_engine too (in case it differs)
debugfs -R "dump /system/bin/update_engine $HOME/ota-work/apctv/ue_july" ~/ota-work/apctv/lp/system_a.img 2>/dev/null
cmp -s $UE ~/ota-work/apctv/ue_july && echo "update_engine identical Feb/July" || echo "update_engine differs Feb/July"
echo "== strings near the custom install code (offset order)"
strings -t x -n 4 $UE | awk '{o=strtonum("0x"$1)} /custom|Custom|burnboot|boot0|toc1|toc0|u-boot|\.fex|by-name\/|mmcblk0boot|force_ro|unzip|ExtractEntry|zip|Reserve0|bootloader|env/ {print}' | grep -vE '_ZN|_ZNK|curl|html|protobuf' | head -80

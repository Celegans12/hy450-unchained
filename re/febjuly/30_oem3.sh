I=<project>/backup/partitions/media_data.img
W=~/ota-work/febjuly/oem; mkdir -p $W
for f in audio_config.ini shortcuts.config customer.prop; do MTOOLS_SKIP_CHECK=1 mcopy -o -n -i $I ::/$f $W/$f 2>/dev/null; done
cd ~/ota-work/tree
echo "== oem audio vs feb vendor"; diff <(tr -d '\r' < $W/audio_config.ini) <(tr -d '\r' < old/vendor/etc/tvconfig/audio_config.ini) && echo same-as-feb
echo "== oem audio vs july vendor"; diff <(tr -d '\r' < $W/audio_config.ini) <(tr -d '\r' < july/vendor/etc/tvconfig/audio_config.ini) | head -12
echo "== oem shortcuts vs feb system"; diff <(tr -d '\r' < $W/shortcuts.config) <(tr -d '\r' < old/system/system/shortcuts.config) | head -20
echo "== customer.prop"; tr -d '\r' < $W/customer.prop | grep -v ChannelKey

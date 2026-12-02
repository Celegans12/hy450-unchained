cd ~/ota-work/vendorlibs
O=<project>/re/vendor
ls lib/hw | tr '\n' ' '; echo
S=lib/hw/sound_trigger.primary.ares.so
readelf -d $S | grep -E "NEEDED|SONAME"
strings -n3 $S > $O/sound_trigger.strings
grep -n -E "14035|PORT|>>>|^[a-z_]+$|usage|trig|abort|list|help|load|unload|ctl|stub|%s" $O/sound_trigger.strings | head -60
echo "== audio.primary needed"; readelf -d lib/hw/audio.primary.*.so | grep NEEDED
grep -l sound_trigger lib/hw/*.so lib/*.so bin/hw/* 2>/dev/null
echo "== audio service"; strings -n6 bin/hw/android.hardware.audio.service | grep -i -E "soundtrigger|sound_trigger|@[0-9]\.[0-9]-impl|optional|mandatory" | head
ls lib/hw | grep -i -E "soundtrigger|sound_trigger"; ls lib | grep -i soundtrigger

cd ~/ota-work/tree
for v in old july; do echo "$v: $(grep -h 'security_patch' $v/system/system/build.prop $v/vendor/build.prop | tr '\n' ' ')"; done
grep -rh 'customer.prop' july/system/system/etc/init/hw/init.rc july/vendor/etc/init/hw/*.rc 2>/dev/null | head -3
grep -rl 'audio_config.ini' july/vendor/lib/*.so july/vendor/lib/hw/*.so 2>/dev/null | head; strings july/vendor/lib/hw/audio.primary.*.so 2>/dev/null | grep 'audio_config.ini'
# changelog strings
grep -rIl -i 'changelog\|update_log\|updateinfo' july/product/etc july/system/system/etc 2>/dev/null | head

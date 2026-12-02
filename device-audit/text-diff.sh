W=~/ota-work/tree; OUT=<project>/ota/analysis/textdiff; mkdir -p $OUT
d() { # part relpath
  o=$W/old/$1/$2; n=$W/new/$1/$2; f=$OUT/$(echo "$1$2" | tr '/' '_' | sed 's/^_*//; s/\._/_/g').diff
  diff -u --label "old/$1/$2" --label "new/$1/$2" "$o" "$n" > "$f" 2>&1 || true
  [ -s "$f" ] && echo "$f ($(grep -c '^[-+][^-+]' $f) lines)"
}
for f in ./system/bin/cp_oem_config.sh ./system/bin/replace_file.sh ./system/build.prop ./system/clear_white_list.ini \
  ./system/etc/init/hw/init.rc ./system/etc/init/init.wireless.property.rc ./system/etc/lmkd_whitelist ./system/etc/prop.default \
  ./system/apex/com.android.media.swcodec/etc/media_codecs.xml ./system/shortcuts.config ./system/system_ext/build.prop \
  ./system/usr/keylayout/Generic.kl ./system/usr/keylayout/Vendor_1d5a_Product_c081.kl ./system/usr/keylayout/sunxi-keyboard.kl; do d system "$f"; done
for f in ./build.prop ./default.prop ./etc/audio_policy_configuration.xml ./etc/init/init.gpu.property.rc ./etc/init/init.wireless.property.rc \
  ./etc/media_codecs.xml ./odm/etc/build.prop ./ueventd.rc ./usr/keylayout/customer_ir_3412.kl ./usr/keylayout/customer_ir_ff00.kl \
  ./usr/keylayout/sunxi-ir-uinput.kl ./usr/keylayout/sunxi-ir-vendor.kl ./usr/keylayout/sunxi-ir.kl; do d vendor "$f"; done
d product ./build.prop
# SELinux policy: compare compiled policy + contexts
for x in system/etc/selinux vendor/etc/selinux product/etc/selinux; do :; done
diff -rq $W/old/system/system/etc/selinux $W/new/system/system/etc/selinux 2>&1 | head
diff -rq $W/old/vendor/etc/selinux $W/new/vendor/etc/selinux 2>&1 | head
diff -rq $W/old/product/etc/selinux $W/new/product/etc/selinux 2>&1 | head

cd ~/ota-work/tree
O=<project>/re/febjuly/out
for v in old july; do echo "$v mlicense curl syms: $(strings product/app/AirPlayServer/lib/arm/libmlicense.so 2>/dev/null | grep -c . ) $(strings $v/product/app/AirPlayServer/lib/arm/libmlicense.so | grep -ciE 'curl_easy|CURLOPT|libcurl')"; done
{
for f in system/system/shortcuts.config system/system/camprjspe.ini system/system/clear_white_list.ini system/system/etc/lmkd_whitelist system/system/apex/com.android.media.swcodec/etc/media_codecs.xml vendor/etc/media_codecs.xml vendor/etc/audio_policy_configuration.xml vendor/etc/tvconfig/audio_config.ini product/etc/config.ini system/system/usr/keylayout/Generic.kl system/system/usr/keylayout/Vendor_1d5a_Product_c081.kl system/system/usr/keylayout/sunxi-keyboard.kl vendor/usr/keylayout/customer_ir_3412.kl vendor/usr/keylayout/customer_ir_ff00.kl vendor/usr/keylayout/sunxi-ir-uinput.kl vendor/usr/keylayout/sunxi-ir-vendor.kl vendor/usr/keylayout/sunxi-ir.kl; do
 echo "######## $f"; diff -w <(tr -d '\r' < old/$f) <(tr -d '\r' < july/$f)
done
echo "######## ramdisk prop.default"; diff ~/ota-work/febjuly/rdf/prop.default ~/ota-work/febjuly/rdj/prop.default
} > $O/configs.diff 2>&1
wc -l $O/configs.diff

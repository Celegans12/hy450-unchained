N=~/ota-work/tree/new/system/system/bin
echo "##### cp_oem_config.sh"; cat $N/cp_oem_config.sh
echo; echo "##### referenced scripts exist?"; for s in remove_oem_app.sh license_file_copytosdcard.sh license_file_copytooem.sh; do ls -l $N/$s 2>&1; done
cd <project>/ota/analysis/textdiff
for f in system_system_clear_white_list.ini.diff system_system_etc_lmkd_whitelist.diff system_system_shortcuts.config.diff \
  system_system_usr_keylayout_Generic.kl.diff vendor_usr_keylayout_customer_ir_3412.kl.diff vendor_usr_keylayout_customer_ir_ff00.kl.diff \
  vendor_usr_keylayout_sunxi-ir.kl.diff system_system_usr_keylayout_Vendor_1d5a_Product_c081.kl.diff vendor_etc_audio_policy_configuration.xml.diff \
  vendor_etc_media_codecs.xml.diff system_system_etc_prop.default.diff vendor_etc_init_init.gpu.property.rc.diff vendor_etc_init_init.wireless.property.rc.diff \
  system_system_etc_init_init.wireless.property.rc.diff vendor_ueventd.rc.diff product_build.prop.diff; do
  echo "##### $f"; grep -E '^[-+][^-+]|^@@' "$f"
done
echo "##### swcodec media_codecs.xml summary"; grep -E '^[-+] *<MediaCodec' system_system_apex_com.android.media.swcodec_etc_media_codecs.xml.diff | head -30

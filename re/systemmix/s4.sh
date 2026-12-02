ls ~/ota-work/julyx/ ~/ota-work/julyx/fwjadx | head; ls ~/ota-work/vapps/jadx | head -80
grep -rl -i 'systemmix' ~/ota-work/julyx ~/ota-work/vapps 2>/dev/null | head -40
echo ==; grep -rl 'com.softwinner' ~/ota-work/julyx/fwjadx 2>/dev/null | head -20
cd ~/ota-work/tree/july
grep -rl -a 'SystemMix' system/system/framework system/system/app system/system/priv-app product vendor/app 2>/dev/null | head
grep -rl -a -E 'admanager_jni|systemmix_jni' system product vendor 2>/dev/null | head

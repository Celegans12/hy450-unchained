cd ~/ota-work/tree
O=<project>/re/febjuly/out
c(){ iconv -f gbk -t utf-8 "$1" 2>/dev/null | tr -d '\r' | sed 's/[ \t]*$//' | grep -v '^\s*##'; }
diff <(c old/product/etc/config.ini) <(c july/product/etc/config.ini) > $O/config_ini.diff; cat $O/config_ini.diff
echo ==== audio policy context
diff -U4 old/vendor/etc/audio_policy_configuration.xml july/vendor/etc/audio_policy_configuration.xml | head -80

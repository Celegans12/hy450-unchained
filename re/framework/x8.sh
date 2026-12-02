#!/bin/bash
# Show vendor-keyword lines in AOSP classes (excluding com/softwinner and vendor HIDL)
D=~/ota-work/julyx/fwjadx
P='htc|hotack|softwinner|\bAw[A-Z]|Prj|hisi|magcubic|tpjz|keystone|hotel|/oem/|Hotack|HTC_|com\.htc|allwinner|sunxi|projector|zeasn|eshare|toofifi|triplesai|aodin'
cd $D
grep -rnE "$P" services/sources framework/sources | grep -vE "sources/com/softwinner|sources/vendor/aw|/hardware/(soundtrigger|contexthub|broadcastradio)|android/widget/|internal/widget|Patterns.java|Ikev2Vpn|strictmode|PhoneWindowManager.java|AwTv" | cut -c1-260

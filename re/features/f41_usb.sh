#!/bin/bash
cd ~/ota-work/vapps/jadx
grep -rln -E "MEDIA_MOUNTED|ACTION_MEDIA_MOUNTED|USB_DEVICE_ATTACHED" --include=*.java MagcubicOS TvdVideo AwSource VideoInputService 2>/dev/null | grep -v -E "androidx|google" | head
F=$(grep -rln -E "MEDIA_MOUNTED" --include=*.java MagcubicOS/sources/com/htc | head -1); echo "F=$F"; [ -n "$F" ] && grep -n -E "MEDIA_MOUNTED|startActivity|Toast|ComponentName|setComponent" $F | head -20
grep -n -E "MEDIA_MOUNTED|USB_DEVICE|uvc|video4linux" ~/ota-work/julyx/fwjadx/services/sources/com/android/server/policy/PhoneWindowManager.java | head

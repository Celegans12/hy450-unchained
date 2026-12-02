#!/bin/bash
cd ~/ota-work/vapps/jadx
grep -rln -E "hdmi_control_enabled|HDMI_CONTROL_ENABLED|hdmi_control_auto|setCECEnable|setArcEnable|HdmiControlManager" --include=*.java . 2>/dev/null | grep -v -E "/android/hardware|androidx" | head -20
cd MagcubicOS/sources; F=com/softwinner/tv/AwTvSystemManager.java; sed -n 150,170p $F
cd ~/ota-work/julyx/fwjadx; grep -rn -E "persist.sys.hdmi.keep_awake|hdmi_control_enabled\"|ro.hdmi.cec|HDMI_CONTROL_AUTO_WAKEUP|HDMI_CONTROL_AUTO_DEVICE_OFF" services/sources/com/android/server/hdmi/*.java 2>/dev/null | head -10

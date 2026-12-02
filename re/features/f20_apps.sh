#!/bin/bash
cd ~/ota-work/vapps/jadx
for k in "hdmi_control|HdmiControl|setHdmiCec|CEC|Cec" "switch_bt_speaker|a2dp.sink|BluetoothSpeaker|fan_off_in_bt" "projective_mode|panelvalue|mirror|ceiling|rear" "gamma|Gamma|setGammaRGB|MEMC|memc|FRC|MotionComp|hdr|HDR" "arc|ARC|spdif|SPDIF|owa|digital_audio|audio_out" "powerOnMode|power_on_mode|boot_mode|AC_ON|acon|PowerOnMode|standby_mode" ; do
 echo "===== $k"
 grep -rl -E "$k" --include=*.java . 2>/dev/null | grep -v -E "/androidx/|/android/support/|/com/google/|/kotlin" | head -15
done

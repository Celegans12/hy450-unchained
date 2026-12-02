cd ~/ota-work
grep -n "PRJSENSOR_OFFSET" julyx/fwjadx/services/sources/com/android/server/policy/PhoneWindowManager.java | head
n=$(grep -n "PRJSENSOR_OFFSET" julyx/fwjadx/services/sources/com/android/server/policy/PhoneWindowManager.java | sed -n 2p | cut -d: -f1); sed -n "$((n-6)),$((n+10))p" julyx/fwjadx/services/sources/com/android/server/policy/PhoneWindowManager.java
echo "#### hdmi_lang"; grep -n "FILE_PATH" vapps/jadx/VideoInputService/sources/com/softwinner/tv/AwOverlayView.java | head; grep -n "FileOutputStream\|FileWriter\|write(" vapps/jadx/VideoInputService/sources/com/softwinner/tv/AwOverlayView.java | head -5
echo "#### bt_list"; grep -n "BT_LIST_OEM_PATH" vapps/jadx/HTC_Wizard_QZ/sources/com/htc/htcsetup_wizard_d55/Service/BluetoothDiscoverService.java | head

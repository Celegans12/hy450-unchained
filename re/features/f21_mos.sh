#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
echo "=== BluetoothSpeakerActivity"
grep -n -E "switch_bt_speaker|a2dp|fan|set_led|PrjScreen|SystemProperties|sendBroadcast|Intent\(|setScanMode|getName|setName|discoverable" com/htc/magcubicos/activity/BluetoothSpeakerActivity.java | head -50
echo "=== PowerActivity bt"
grep -n -E "speaker|Speaker|bt_|a2dp" com/htc/magcubicos/activity/PowerActivity.java | head
echo "=== ProjectActivity"
grep -n -E "panelvalue|projective|mirror|setProp|SystemProperties|PrjScreen|store_prj|Mode|case " com/htc/magcubicos/activity/ProjectActivity.java | head -60
echo "=== OtherSettings power on"
grep -n -i -E "power|boot|mode|SystemProperties" com/htc/magcubicos/activity/OtherSettingsActivity.java | head -40

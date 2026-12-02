#!/bin/bash
cd ~/ota-work/vapps/jadx
grep -n -E "hdmi_control|Cec|CEC|Arc|ARC" AwLiveTv/sources/com/softwinner/awlivetv/MainActivity.java | head -15
grep -n -E "hdmi_control|Cec|CEC|HdmiControl|onTvEvent|oneTouch|ACTIVE_SOURCE|HdmiDeviceInfo" VideoInputService/sources/com/softwinner/vis/HdmiInputService.java | head -15

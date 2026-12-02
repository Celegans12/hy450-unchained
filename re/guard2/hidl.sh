#!/bin/bash
F=~/ota-work/vapps/jadx/MagcubicOS/sources/vendor/aw/homlet/tvsystem/tvserver/V1_0/ITvServer.java
python3 <project>/re/guard2/hidl.py $F PQ Picture SubDeviceSetSource SubDeviceGetSource Monitor Source HDMI Hotplug Signal ColorTemp Callback | head -80
grep -n 'kInterfaceName\|interfaceDescriptor' $F | head -3

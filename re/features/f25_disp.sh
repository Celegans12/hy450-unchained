#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F=$(grep -rl "class DisplaySettingsActivity" com/htc | head -1); echo $F
grep -n -E "config\.(red|green|blue|brightness|brightnessSystem|brightnessLevel)|WBValue|Gamma|setColorTemp|RGB|factory|EnumWB|setBasicControl|dynamic|Backlight" $F | head -40
echo ---- ITvServer gamma/hdr/memc/pip/power
F2=vendor/aw/homlet/tvsystem/tvserver/V1_0/ITvServer.java
grep -n -E "^\s+(int|void|boolean|String|ArrayList|[A-Za-z_]+) [a-zA-Z]+\(" $F2 | grep -i -E "gamma|hdr|memc|frc|pip|power|wake|cec|arc|standby|lowlatency|game|range|scene|aspect|overscan|mute|led|backlight|edid|timer|sleep|blue|cover|pattern" | head -70

#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F=$(grep -rl "boolean deviceModeTestHigh" com/htc/magcubicos | head -1); echo $F
grep -n -E "public (boolean|int|String)" $F | head -80
grep -rn "shortcuts.config\|config.json\|parseConfig" com/htc/magcubicos --include=*.java | head -8

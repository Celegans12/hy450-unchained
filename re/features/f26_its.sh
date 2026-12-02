#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F2=vendor/aw/homlet/tvsystem/tvserver/V1_0/ITvServer.java
grep -o -E "^\s+[A-Za-z_<>,]+ [a-zA-Z0-9_]+\(" $F2 | awk '{print $2}' | tr -d '(' | sort -u | tr '\n' ' '
echo; echo ---PQControl
F=$(grep -rl "class PQControl" . | head -1); echo $F
grep -n -E "public .*\(|mTvServer\.|\.factorySet|\.set[A-Z]" $F | head -60

#!/bin/bash
cd ~/ota-work/vapps/jadx
grep -rn -E "setPQValue\((1[4-9]|2[0-9])," --include=*.java . | grep -v androidx | head -20
grep -rn -E "PQ_TYPE_[A-Z_]+ = (1[4-9]|2[0-9])" --include=*.java . | head -20
grep -rn -i -E "LowLatency|low_latency|ALLM|GameMode|game_mode" --include=*.java MagcubicOS/sources/com tpjz_allwinner/sources/com AwLiveTv/sources VideoInputService/sources 2>/dev/null | head -10

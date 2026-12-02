#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
sed -n 214,226p com/softwinner/tv/AwTvSystemManager.java
sed -n 455,470p com/softwinner/tv/AwTvDisplayManager.java
grep -n "enum EnumVideoPCMode" -A6 com/softwinner/tv/common/AwTvDisplayTypes.java
cat vendor/aw/homlet/tvsystem/tvserver/V1_0/PQType.java | grep "static final int"

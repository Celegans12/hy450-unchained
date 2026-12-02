#!/bin/bash
cd ~/ota-work/tree/july
echo "== rc refs"; grep -rn -B2 -A6 "appsdisable\|start_app.sh" --include=*.rc . 2>/dev/null | head -60
echo "== appsdisable"; file system/system/bin/appsdisable; head -c 1500 system/system/bin/appsdisable | strings | head -40
echo "== start_app.sh"; cat system/system/bin/start_app.sh | head -60
echo "== multi_ir / tvserver rc"; grep -rn -A5 "service multi_ir\|service tvserver" --include=*.rc . | head -30
echo "== oem chmod"; grep -rn "/oem" --include=*.rc . | head -30
echo "== remote.txt / hctosys / code_prj / fan2power / CameraGpio in rc"; grep -rn "remote.txt\|code_prj\|fan2power\|CameraGpio\|class/prj" --include=*.rc . | head

#!/bin/bash
cd ~/ota-work/julyx/fwjadx/framework/sources/android/os
grep -n -E "public static|/sys/|/Reserve0|persist\.|/dev/" PrjScreen.java | head -120

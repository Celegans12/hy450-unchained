#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux/docs
cat $R/guides/keystone.md | head -150
echo =====CEC
grep -n -i -E "cec|arc|spdif|owa|earc" $R/subsystems/hdmi-in.md $R/subsystems/audio.md $R/hardware.md $R/subsystems/arisc.md $R/subsystems/standby.md | head -60

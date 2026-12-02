#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux/docs
sed -n 84,175p $R/hardware.md
echo ===AUDIO
sed -n 1,80p $R/subsystems/audio.md

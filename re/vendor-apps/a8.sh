#!/bin/bash
D=<project>/re/vendor-apps/src/softwinner; mkdir -p $D
cp ~/ota-work/vapps/jadx/MagcubicOS/sources/com/softwinner/PQControl.java $D/
S=~/ota-work/julyx/jadx/com.softwinner.tv/sources/com/softwinner
cp $S/TvAudioControl.java $S/tv/AwTvSourceManager.java $S/tv/AwTvAudioManager.java $S/tv/AwTvDisplayManager.java $D/
wc -l $D/*

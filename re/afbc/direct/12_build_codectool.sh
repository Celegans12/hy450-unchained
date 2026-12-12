#!/bin/bash
# Build the AOSP 'codec' CLI (frameworks/av/cmds/stagefright, renders MediaCodec output to a SurfaceFlinger surface).
T=$HOME/aosp17
while pgrep -f '[s]oong_ui --build-mode|[b]in/ninja' > /dev/null; do sleep 10; done
cd $T && source build/envsetup.sh >/dev/null && lunch aosp_hy450_tv_mali-cp2a-userdebug >/dev/null && m codec > $HOME/afbc-direct/build-codectool.log 2>&1
echo "rc=$?"; tail -3 $HOME/afbc-direct/build-codectool.log
cp $T/out/target/product/*/system/bin/codec <project>/re/afbc/direct/codec-tool && ls -la <project>/re/afbc/direct/codec-tool

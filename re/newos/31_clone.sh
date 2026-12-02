#!/bin/bash
# Working clone of the mainline H713 project for the HY450 build, plus the submodules the boot chain needs.
set -e
S=~/fwdl/repos/allwinner-h713-linux
B=~/build/h713
mkdir -p ~/build
[ -d $B/.git ] || git clone -q $S $B
cd $B
git log -1 --format='%h %cd %s'
git submodule update --init --depth 1 mainline/external/u-boot mainline/external/arm-trusted-firmware mainline/external/sunxi-tools 2>&1 | tail -5
git submodule status
du -sh mainline/external/*

#!/bin/bash
# decompile July framework classes of interest (single-class)
J=~/ota-tools/jadx/bin/jadx; F=~/ota-work/julyx/fw/framework; O=<project>/re/vendor-apps/src/fw; mkdir -p $O
$J -q --no-res --single-class android.os.PrjScreen --single-class-output $O/PrjScreen.java $F/framework.jar 2>&1 | tail -2
$J -q --no-res --single-class com.android.server.policy.PhoneWindowManager --single-class-output $O/PhoneWindowManager.java $F/services.jar 2>&1 | tail -2
ls -la $O

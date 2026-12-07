#!/bin/bash
# Host checks for the keystone app (WSL; no device, no AOSP build, writes only to a temp dir):
#  1. TiltModel: for pitches -30..30 deg and lens shifts 0/0.5/1 the corrected quad must land on
#     the wall as an axis-aligned, centred 16:9 rectangle (forward-projected with the same model).
#  2. The app sources compile against the built Android 17 framework (hidden APIs included).
set -e
K=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
J=${JDK:-$HOME/aosp17/prebuilts/jdk/jdk21/linux-x86/bin}
FW=${FW:-$HOME/aosp17/out/soong/.intermediates/frameworks/base/framework/android_common/turbine-combined/framework.jar}

mkdir -p $T/model
$J/javac -d $T/model $K/src/org/hy450/keystone/TiltModel.java $K/tests/TiltModelTest.java
$J/java -cp $T/model TiltModelTest

if [ -f "$FW" ]; then
  mkdir -p $T/app $T/gen/org/hy450/keystone
  printf 'package org.hy450.keystone;\npublic final class R { public static final class string { public static final int app_name=0; } public static final class drawable { public static final int banner=0; } }\n' \
    > $T/gen/org/hy450/keystone/R.java
  $J/javac -Xlint:all,-options -cp "$FW" -d $T/app $K/src/org/hy450/keystone/*.java $T/gen/org/hy450/keystone/R.java
  echo "app sources compile against $(basename $FW)"
fi
rm -rf $T

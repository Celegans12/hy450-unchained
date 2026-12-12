#!/bin/bash
# Host check for the projection code (WSL): compiles the app against the built framework.jar and runs
# tests/ProjectionRemapTest. Output goes to a new directory under ~/build/h713/projection-build (kept).
set -e
K=$(cd "$(dirname "$0")/.." && pwd)
J=${JDK:-$HOME/aosp17/prebuilts/jdk/jdk21/linux-x86/bin}
FW=${FW:-$HOME/aosp17/out/soong/.intermediates/frameworks/base/framework/android_common/turbine-combined/framework.jar}
T=$HOME/build/h713/projection-build/hosttest-$(date +%s)
mkdir -p $T/app $T/gen/org/hy450/keystone
printf 'package org.hy450.keystone;\npublic final class R { public static final class string { public static final int app_name=0; } public static final class drawable { public static final int banner=0; } }\n' \
  > $T/gen/org/hy450/keystone/R.java
$J/javac -Xlint:all,-options -cp "$FW" -d $T/app $K/src/org/hy450/keystone/*.java $K/tests/ProjectionRemapTest.java \
  $T/gen/org/hy450/keystone/R.java
# Keystone/Projection only touch android.* inside methods the test does not call
$J/java -cp "$T/app:$FW" org.hy450.keystone.ProjectionRemapTest

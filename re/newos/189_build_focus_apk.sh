#!/bin/bash
# Build the focus-key app (device/magcubic/hy450/apps/HY450Focus) as a standalone APK with the AOSP tree's tools,
# for `adb install` on a running build (the image build adds it through PRODUCT_PACKAGES). Output: ~/build/h713/HY450Focus.apk
set -euo pipefail
A=~/aosp17; T=$A/out/host/linux-x86/bin
S=<project>/mods/android-hy450/device/magcubic/hy450/apps/HY450Focus
W=$(mktemp -d); J=$A/prebuilts/jdk/jdk21/linux-x86/bin
JAR=$A/prebuilts/sdk/current/public/android.jar
mkdir -p $W/classes $W/dex $W/gen
$T/aapt2 compile --dir $S/res -o $W/res.zip
$T/aapt2 link -o $W/base.apk -I $JAR --manifest $S/AndroidManifest.xml --java $W/gen $W/res.zip
$J/javac -source 8 -target 8 -bootclasspath $JAR -cp $JAR -d $W/classes $(find $S/src $W/gen -name '*.java') 2>&1 | grep -v -i warning || true
$J/java -cp $A/out/host/linux-x86/framework/d8.jar com.android.tools.r8.D8 --min-api 30 --lib $JAR --output $W/dex $(find $W/classes -name '*.class')
cd $W && cp base.apk unsigned.apk && (cd dex && zip -q ../unsigned.apk classes.dex)
$T/zipalign -f -p 4 unsigned.apk aligned.apk
$J/java -jar $A/out/host/linux-x86/framework/apksigner.jar sign --key $A/build/make/target/product/security/platform.pk8 \
  --cert $A/build/make/target/product/security/platform.x509.pem --out ~/build/h713/HY450Focus.apk aligned.apk
ls -la ~/build/h713/HY450Focus.apk; rm -rf $W

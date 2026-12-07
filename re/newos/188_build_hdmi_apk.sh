#!/bin/bash
# Build the HDMI viewer (device/magcubic/hy450/apps/HY450Hdmi) as a standalone APK with the AOSP tree's tools, for
# `adb install` on a running build (the image build adds it through PRODUCT_PACKAGES). Output: ~/build/h713/HY450Hdmi.apk
set -euo pipefail
A=~/aosp17; T=$A/out/host/linux-x86/bin
S=<project>/mods/android-hy450/device/magcubic/hy450/apps/HY450Hdmi
W=$(mktemp -d); J=$A/prebuilts/jdk/jdk21/linux-x86/bin
# system SDK: the TV input service uses TvInputHardwareInfo (@SystemApi)
JAR=$A/prebuilts/sdk/current/system/android.jar
NDK=~/build/h713/gpu-android/android-ndk-r30/toolchains/llvm/prebuilt/linux-x86_64/bin
mkdir -p $W/res $W/classes $W/dex $W/lib/arm64-v8a
$NDK/aarch64-linux-android30-clang++ -std=c++17 -O2 -fPIC -shared -static-libstdc++ $S/jni/hdmi_jni.cpp \
  -lEGL -lGLESv2 -landroid -llog -o $W/lib/arm64-v8a/libhy450hdmi_jni.so
$T/aapt2 compile --dir $S/res -o $W/res.zip
sed 's/android:extractNativeLibs="false"/android:extractNativeLibs="true"/' $S/AndroidManifest.xml > $W/AndroidManifest.xml
$T/aapt2 link -o $W/base.apk -I $JAR --manifest $W/AndroidManifest.xml --min-sdk-version 30 --target-sdk-version 35 --version-code 1000 --version-name hy450-dev $W/res.zip
$J/javac -source 8 -target 8 -bootclasspath $JAR -cp $JAR -d $W/classes $(find $S/src -name '*.java') 2>&1 | grep -v warning || true
$J/java -cp $A/out/host/linux-x86/framework/d8.jar com.android.tools.r8.D8 --min-api 30 --lib $JAR --output $W/dex $(find $W/classes -name '*.class')
cd $W && cp base.apk unsigned.apk && (cd dex && zip -q ../unsigned.apk classes.dex) && zip -q unsigned.apk lib/arm64-v8a/libhy450hdmi_jni.so
$T/zipalign -f -p 4 unsigned.apk aligned.apk
$J/java -jar $A/out/host/linux-x86/framework/apksigner.jar sign --key $A/build/make/target/product/security/platform.pk8 \
  --cert $A/build/make/target/product/security/platform.x509.pem --out ~/build/h713/HY450Hdmi.apk aligned.apk
ls -la ~/build/h713/HY450Hdmi.apk; rm -rf $W

#!/bin/bash
# Grep decompiled sources for listeners, URLs, control commands; strings on native libs
W=~/ota-work/casting; OUT=<project>/re/casting/raw/grep; mkdir -p $OUT
for d in $W/jadx/*; do
  n=$(basename $d); S=$d/sources
  # skip well-known third-party libs for URL grep noise
  grep -rnoE "https?://[A-Za-z0-9._:/%?=&-]+" $S --include=*.java | grep -vE "schemas.android|w3.org|apache.org|xmlpull|/androidx/|/android/support/|xml.org|purl.org|ns.adobe|upnp.org/(schemas|metadata)|schemas.xmlsoap|example.com|github.com/square" | sort -u > $OUT/$n.urls.txt
  grep -rnE "new (ServerSocket|DatagramSocket|MulticastSocket|ServerSocketChannel)|\.bind\(|ServerSocketChannel.open|NanoHTTPD|setPort\(|PORT *=|_PORT|port *= *[0-9]{3,5}" $S --include=*.java | grep -vE "/androidx/|okhttp3/internal" > $OUT/$n.sockets.txt
  grep -rnE "pm install|installPackage|PackageInstaller|Runtime.getRuntime\(\)\.exec|ProcessBuilder|injectInputEvent|\"input keyevent|setprop|SystemProperties.set|screencap|createVirtualDisplay|MediaProjection" $S --include=*.java | grep -vE "/androidx/" > $OUT/$n.control.txt
  grep -rnE "getMacAddress|wlan0/address|ANDROID_ID|getSerial|Build.SERIAL|ro.serialno|getLatitude|getLastKnownLocation|getImei|getDeviceId" $S --include=*.java | grep -vE "/androidx/" > $OUT/$n.ids.txt
  ls $S > $OUT/$n.pkgs.txt
done
for so in $(find $W/apk -path '*lib/arm/*.so'); do
  n=$(basename $so)
  strings -n 6 $so > $OUT/strings_$n.txt
done

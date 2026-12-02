#!/bin/bash
# Pair each NDK zip name on the download page with the SHA-1 that follows it, and check ours.
cd ~/build/h713/gpu-android/src
curl -fsSL https://developer.android.com/ndk/downloads | tr '\n' ' ' | grep -oE 'android-ndk-r30[^"<]*\.(zip|dmg)|[0-9a-f]{40}' | paste - - | sort -u
echo "ours: $(sha1sum ndk.zip | cut -c1-40)  $(stat -c %s ndk.zip) bytes"

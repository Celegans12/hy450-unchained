#!/bin/bash
# Build codecbench for arm64 Android with the NDK in ~/build/h713/gpu-android/android-ndk-r30.
set -e
N=~/build/h713/gpu-android/android-ndk-r30
D=$(dirname "$(readlink -f "$0")")
$N/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android30-clang -O2 -Wall -o $D/codecbench $D/codecbench.c -lmediandk -landroid -ldl
file $D/codecbench
# 32-bit build for stock (its userspace is 32-bit only)
$N/toolchains/llvm/prebuilt/linux-x86_64/bin/armv7a-linux-androideabi30-clang -O2 -Wall -o $D/codecbench32 $D/codecbench.c -lmediandk -landroid -ldl
file $D/codecbench32

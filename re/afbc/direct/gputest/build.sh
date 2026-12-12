N=~/build/h713/gpu-android/android-ndk-r30
cd <project>/re/afbc/direct/gputest
$N/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android30-clang -O2 -Wall -Wno-unused-result -o afbcgpu afbcgpu.c -lEGL -lGLESv2 -landroid -lnativewindow -ldl -lm
ls -la afbcgpu

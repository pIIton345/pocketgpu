#!/bin/bash
# Build the Android receiver (server.c) with NDK clang. No Visual Studio or Android Studio required.
#   build_android.sh [out_dir]      default is D:/iphone-rpc/work/android/out
# Builds both arm64 (device) and x86_64 (emulator). Besides the receiver (server_<arch>), also builds the on-device standalone test gzlike_<arch>
# (run via adb push + adb shell; see top of tests/gzlike.c). Built with -g and no sidecar .debug file (adb push does not strip).
set -e
NDK=${NDK:-/d/android-sdk/ndk/27.3.13750724}
BIN=$NDK/toolchains/llvm/prebuilt/windows-x86_64/bin
API=${API:-29}   # App minSdk (29). Setting 30 would allow API 30 symbols (e.g. AMEDIAFORMAT_KEY_LOW_LATENCY) to link, breaking startup on Android 10
cd "$(dirname "$0")"
OUT=${1:-/d/iphone-rpc/work/android/out}
VKH=-I/d/iphone-rpc/third_party/Vulkan-Headers/include
mkdir -p "$OUT"
for a in aarch64 x86_64; do
    # libvulkan.so is preinstalled on Android; -llog is for logcat
    "$BIN/${a}-linux-android${API}-clang.cmd" -O2 -g -Wall -Wextra -Wno-unused-parameter -Wno-unused-variable -Wno-unused-but-set-variable \
        -Wno-unused-function $VKH -DVR_SERVER_MAIN remote/server.c -o "$OUT/server_$a" -lvulkan -llog -lm -lmediandk
    echo "Receiver ($a): $OUT/server_$a"
    # Test mimicking GZDoom's Vulkan usage; uses the device's libvulkan.so directly (bypasses receiver and PC)
    "$BIN/${a}-linux-android${API}-clang.cmd" -O2 -g -Wall -Wextra -Wno-unused-parameter $VKH tests/gzlike.c -o "$OUT/gzlike_$a" -lm
    echo "Test ($a): $OUT/gzlike_$a"
done

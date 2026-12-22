#!/bin/sh
# Builds the Swift library and the app. Runs inside the mlp-android container.
set -e
cd "$(dirname "$0")"
native="--package-path native -c release --swift-sdk swift-6.4.4-RELEASE_android --triple aarch64-unknown-linux-android31 --static-swift-stdlib"
swift build $native
libs=app/build/swift/arm64-v8a
mkdir -p $libs
cp "$(swift build $native --show-bin-path)/libNative.so" "$ANDROID_NDK_HOME"/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so $libs
gradle --no-daemon assembleDebug

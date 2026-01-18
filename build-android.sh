#!/usr/bin/env bash
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ANDROID_NDK="${ANDROID_NDK:-$ANDROID_HOME/ndk/27.1.12297006}"
BUILD_TOOLS_VERSION=34.0.0
API_LEVEL=34
ABI=x86_64

export ANDROID_HOME ANDROID_NDK

TOOLCHAIN="$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64"
CC="$TOOLCHAIN/bin/${ABI}-linux-android${API_LEVEL}-clang"
export CC

ROOT_DIR="$(pwd)"
JNI_DIR="$ROOT_DIR/jni"
GO_OUT_DIR="$ROOT_DIR/go/build/$ABI"
JNI_BUILD_DIR="$JNI_DIR/build"
APK_LIB_DIR="$ROOT_DIR/lib/$ABI"
NDK_LIB_DIR="$ROOT_DIR/libs/$ABI"
BUILD_TOOLS="$ANDROID_HOME/build-tools/$BUILD_TOOLS_VERSION"

for bin in "$ANDROID_NDK/ndk-build" "$BUILD_TOOLS/aapt" "$BUILD_TOOLS/zipalign" "$BUILD_TOOLS/apksigner" adb; do
    if ! command -v "$bin" >/dev/null 2>&1 && [ ! -x "$bin" ]; then
        echo "Missing tool: $bin"
        exit 1
    fi
done

if [ ! -f "$GO_OUT_DIR/libgo.so" ]; then
    echo "Go library not found: $GO_OUT_DIR/libgo.so"
    exit 1
fi

mkdir -p "$JNI_BUILD_DIR"

cp "$GO_OUT_DIR/libgo.so" "$JNI_BUILD_DIR/"
cp "$GO_OUT_DIR/libgo.h"  "$JNI_BUILD_DIR/"

echo "Copied Go artifacts to JNI build directory"

echo "Running ndk-build"
"$ANDROID_NDK/ndk-build"

mkdir -p "$APK_LIB_DIR"

cp "$NDK_LIB_DIR/libmain.so" "$APK_LIB_DIR/"
cp "$NDK_LIB_DIR/libgo.so"   "$APK_LIB_DIR/"

echo "Native libraries staged for APK"

"$BUILD_TOOLS/aapt" package -f -m \
    -F app.unaligned.apk \
    -M AndroidManifest.xml \
    -S res \
    -I "$ANDROID_HOME/platforms/android-$API_LEVEL/android.jar"

"$BUILD_TOOLS/aapt" add app.unaligned.apk "lib/$ABI/libmain.so"
"$BUILD_TOOLS/aapt" add app.unaligned.apk "lib/$ABI/libgo.so"

"$BUILD_TOOLS/zipalign" -f 4 app.unaligned.apk app.apk

if [ ! -f debug.keystore ]; then
    keytool -genkey -v \
        -keystore debug.keystore \
        -storepass android \
        -alias androiddebugkey \
        -keypass android \
        -keyalg RSA \
        -validity 10000 \
        -dname "CN=Android Debug,O=Android,C=US"
fi

"$BUILD_TOOLS/apksigner" sign \
    --ks debug.keystore \
    --ks-pass pass:android \
    app.apk

adb install -r app.apk

echo "Shared library dependencies:"
readelf -d "$NDK_LIB_DIR/libmain.so" | grep NEEDED || true

echo "Build and install complete"

#!/usr/bin/env bash
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ANDROID_NDK="${ANDROID_NDK:-$ANDROID_HOME/ndk/27.1.12297006}"
BUILD_TOOLS_VERSION=34.0.0
API_LEVEL=34

ABIS=("x86_64" "arm64-v8a")

export ANDROID_HOME ANDROID_NDK

ROOT_DIR="$(pwd)"
JNI_DIR="$ROOT_DIR/jni"
BUILD_TOOLS="$ANDROID_HOME/build-tools/$BUILD_TOOLS_VERSION"

for bin in "$ANDROID_NDK/ndk-build" "$BUILD_TOOLS/aapt" "$BUILD_TOOLS/zipalign" "$BUILD_TOOLS/apksigner" adb; do
    if ! command -v "$bin" >/dev/null 2>&1 && [ ! -x "$bin" ]; then
        echo "Missing tool: $bin"
        exit 1
    fi
done

echo "Staging Go artifacts for multiple architectures..."
for ABI in "${ABIS[@]}"; do
    GO_OUT_DIR="$ROOT_DIR/go/build/$ABI"
    JNI_ABI_DIR="$JNI_DIR/build/$ABI" 

    if [ ! -f "$GO_OUT_DIR/libgo.so" ]; then
        echo "Error: Go library not found for $ABI at $GO_OUT_DIR/libgo.so"
        echo "Did you compile Go for $ABI?"
        exit 1
    fi

    mkdir -p "$JNI_ABI_DIR"
    cp "$GO_OUT_DIR/libgo.so" "$JNI_ABI_DIR/"
    
    cp "$GO_OUT_DIR/libgo.h" "$JNI_DIR/"
done

echo "Running ndk-build..."
"$ANDROID_NDK/ndk-build"

echo "Packaging resources..."
"$BUILD_TOOLS/aapt" package -f -m \
    -F app.unaligned.apk \
    -M AndroidManifest.xml \
    -S res \
    -I "$ANDROID_HOME/platforms/android-$API_LEVEL/android.jar"

echo "Adding native libraries to APK..."
for ABI in "${ABIS[@]}"; do
    APK_LIB_DIR="$ROOT_DIR/lib/$ABI"
    NDK_LIB_DIR="$ROOT_DIR/libs/$ABI"

    mkdir -p "$APK_LIB_DIR"

    cp "$NDK_LIB_DIR/libmain.so" "$APK_LIB_DIR/"
    cp "$NDK_LIB_DIR/libgo.so"   "$APK_LIB_DIR/"

    "$BUILD_TOOLS/aapt" add app.unaligned.apk "lib/$ABI/libmain.so"
    "$BUILD_TOOLS/aapt" add app.unaligned.apk "lib/$ABI/libgo.so"
done

echo "Zipaligning APK..."
"$BUILD_TOOLS/zipalign" -f 4 app.unaligned.apk app.apk

if [ ! -f debug.keystore ]; then
    echo "Generating debug keystore..."
    keytool -genkey -v \
        -keystore debug.keystore \
        -storepass android \
        -alias androiddebugkey \
        -keypass android \
        -keyalg RSA \
        -validity 10000 \
        -dname "CN=Android Debug,O=Android,C=US"
fi

echo "Signing APK..."
"$BUILD_TOOLS/apksigner" sign \
    --ks debug.keystore \
    --ks-pass pass:android \
    app.apk

echo "====================================="
for ABI in "${ABIS[@]}"; do
    echo "Dependencies for $ABI:"
    readelf -d "$ROOT_DIR/libs/$ABI/libmain.so" | grep NEEDED || true
    echo "-------------------------------------"
done

echo "Installing to device/emulator..."
adb install -r app.apk

echo "Android build and install complete!"

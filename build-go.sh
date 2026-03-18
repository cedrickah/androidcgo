#!/usr/bin/env bash
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ANDROID_NDK="${ANDROID_NDK:-$ANDROID_HOME/ndk/27.1.12297006}"
TOOLCHAIN="$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64"

export ANDROID_HOME ANDROID_NDK

API_LEVEL=34
ROOT_DIR="$(pwd)"
GO_DIR="$ROOT_DIR/go"
LDFLAGS="-s -w -extldflags=-Wl,-soname,libgo.so"

if [ ! -d "$GO_DIR" ]; then
    echo "Go directory not found: $GO_DIR"
    exit 1
fi

# Define the Architectures to build; format: "GoArch:AndroidTarget"
ARCHS=("amd64:x86_64-linux-android" "arm64:aarch64-linux-android")

for entry in "${ARCHS[@]}"; do
    GARCH="${entry%%:*}"
    GTARGET="${entry#*:}"
    
    TARGET_TRIPLE="${GTARGET}${API_LEVEL}"
    export CC="$TOOLCHAIN/bin/${TARGET_TRIPLE}-clang"
    export CGO_ENABLED=1
    export GOOS=android
    export GOARCH="$GARCH"

    case $GARCH in
        amd64) ABI="x86_64" ;;
        arm64) ABI="arm64-v8a" ;;
    esac

    OUT_DIR="$GO_DIR/build/$ABI"

    echo "----------------------------------------------------"
    echo "Building Go for $ABI ($GARCH)"
    echo "Using CC: $CC"
    
    if [ ! -x "$CC" ]; then
        echo "Error: Android clang not found at $CC"
        exit 1
    fi

    mkdir -p "$OUT_DIR"
    
    (
        cd "$GO_DIR"
        go build \
            -buildmode=c-shared \
            -ldflags="$LDFLAGS" \
            -o "$OUT_DIR/libgo.so" .
    )

    echo "Completed: $OUT_DIR/libgo.so"
done

echo "----------------------------------------------------"
echo "Go build complete!"

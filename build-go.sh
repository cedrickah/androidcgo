#!/usr/bin/env bash
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ANDROID_NDK="${ANDROID_NDK:-$ANDROID_HOME/ndk/27.1.12297006}"
TOOLCHAIN="$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64"

export ANDROID_HOME ANDROID_NDK

API_LEVEL=34
TARGET=x86_64-linux-android$API_LEVEL
CC="$TOOLCHAIN/bin/$TARGET-clang"

export CC

export CGO_ENABLED=1
export GOOS=android
export GOARCH=amd64

LDFLAGS="-s -w -extldflags=-Wl,-soname,libgo.so"

ROOT_DIR="$(pwd)"
GO_DIR="$ROOT_DIR/go"
OUT_DIR="$GO_DIR/build/x86_64"

if [ ! -x "$CC" ]; then
    echo "Android clang not found: $CC"
    exit 1
fi

if [ ! -d "$GO_DIR" ]; then
    echo "Go directory not found: $GO_DIR"
    exit 1
fi

mkdir -p "$OUT_DIR"
cd "$GO_DIR"

go build \
    -buildmode=c-shared \
    -ldflags="$LDFLAGS" \
    -o "$OUT_DIR/libgo.so"

echo "Go build completed: $OUT_DIR/libgo.so"

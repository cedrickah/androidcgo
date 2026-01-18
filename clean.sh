#!/usr/bin/env bash
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ANDROID_NDK="${ANDROID_NDK:-$ANDROID_HOME/ndk/27.1.12297006}"

export ANDROID_HOME ANDROID_NDK

if [[ -x "$ANDROID_NDK/ndk-build" && -f "jni/build/libgo.so" ]]; then
    echo "Running ndk-build clean"
    "$ANDROID_NDK/ndk-build" clean
else
    echo "Skipping ndk-build clean"
fi

# -------------------------------
# Remove APKs safely
# -------------------------------
shopt -s nullglob
for apk in *.apk; do
    rm -f "$apk"
    echo "Removed $apk"
done

# -------------------------------
# Remove build artifacts
# -------------------------------
CLEAN_DIRS=(
    go/build
    jni/build
    libs
    lib
    obj
)

for dir in "${CLEAN_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        rm -rf "$dir"
        echo "Removed $dir"
    fi
done

# -------------------------------
# Remove generated files
# -------------------------------
CLEAN_FILES=(
    app.apk.idsig
    debug.keystore
)

for file in "${CLEAN_FILES[@]}"; do
    if [ -f "$file" ]; then
        rm -f "$file"
        echo "Removed $file"
    fi
done

echo "Clean complete"

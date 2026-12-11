#!/bin/bash
set -euo pipefail

THEOS_DIR="${THEOS:-$HOME/theos}"
TOOLCHAIN="$THEOS_DIR/toolchain/linux/iphone/bin"
if [ ! -d "$TOOLCHAIN" ]; then
    TOOLCHAIN="$(dirname "$(ls "$THEOS_DIR"/toolchain/*/iphone/bin/clang 2>/dev/null | head -n 1)")"
fi
SDK="${THEOS_SDK:-$(ls -d "$THEOS_DIR"/sdks/iPhoneOS*.sdk | sort -V | tail -n 1)}"
LOGOS="$THEOS_DIR/bin/logos.pl"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$SCRIPT_DIR/build"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$OUT_DIR"

"$LOGOS" "$SCRIPT_DIR/Tweak.x" | sed '/CydiaSubstrate/d' > "$TMP_DIR/Tweak.m"

COMMON_FLAGS=(
    -isysroot "$SDK"
    -shared
    -fobjc-arc
    -O2
    -DTWIMMORTAL_JAILED=1
    -I"$SCRIPT_DIR/jailed_include"
    -I"$SCRIPT_DIR"
    -Wno-deprecated-declarations
    -Wno-unused-function
    -framework Foundation
    -framework CoreFoundation
    -framework CoreGraphics
    -framework UIKit
    -framework AVFoundation
    -framework AVKit
    -framework AudioToolbox
    -framework CoreMedia
    -framework Network
    -framework Security
    -framework QuartzCore
    -lobjc
    -install_name @rpath/TWImmortal_TrollStore.dylib
)

echo "Compiling TWImmortal (TrollStore) arm64..."
"$TOOLCHAIN/clang" -target arm64-apple-ios15.0 "${COMMON_FLAGS[@]}" \
    "$TMP_DIR/Tweak.m" "$SCRIPT_DIR/Settings.m" "$SCRIPT_DIR/DropsManager.m" "$SCRIPT_DIR/JailedHook.m" \
    -o "$TMP_DIR/TWImmortal_arm64.dylib"

echo "Compiling TWImmortal (TrollStore) arm64e..."
"$TOOLCHAIN/clang" -target arm64e-apple-ios15.0 "${COMMON_FLAGS[@]}" \
    "$TMP_DIR/Tweak.m" "$SCRIPT_DIR/Settings.m" "$SCRIPT_DIR/DropsManager.m" "$SCRIPT_DIR/JailedHook.m" \
    -o "$TMP_DIR/TWImmortal_arm64e.dylib"

echo "Creating universal dylib & ad-hoc signing..."
"$TOOLCHAIN/lipo" -create "$TMP_DIR/TWImmortal_arm64.dylib" "$TMP_DIR/TWImmortal_arm64e.dylib" \
    -output "$OUT_DIR/TWImmortal_TrollStore.dylib"
ldid -S "$OUT_DIR/TWImmortal_TrollStore.dylib"

echo "Verifying linkage..."
"$TOOLCHAIN/otool" -L "$OUT_DIR/TWImmortal_TrollStore.dylib"
ls -lh "$OUT_DIR/TWImmortal_TrollStore.dylib"

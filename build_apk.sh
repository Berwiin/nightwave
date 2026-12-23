#!/bin/bash
# Sestavi Nightwave.apk pro Android 7 a novejsi (Mac, Linux i Git Bash na Windows).
set -euo pipefail
cd "$(dirname "$0")"
scripts/prepare.sh android
build() { flutter build apk --release --target-platform android-arm,android-arm64 --split-debug-info=build/debug-info; }
# Pri vypadku site jeden dalsi pokus.
build || { sleep 20; build; }
mkdir -p build/out
cp build/app/outputs/flutter-apk/app-release.apk build/out/Nightwave.apk
echo "APK je tady: $(pwd)/build/out/Nightwave.apk"

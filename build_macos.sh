#!/bin/bash
# Sestavi Nightwave.dmg pro macOS 11 a novejsi (Apple Silicon i Intel).
# Po otevreni je v okne aplikace a vedle ni slozka Aplikace, staci pretahnout.
set -euo pipefail
cd "$(dirname "$0")"
scripts/prepare.sh macos
flutter build macos --release
scripts/make_dmg.sh build/macos/Build/Products/Release/Nightwave.app build/out/Nightwave.dmg
echo "DMG je tady: $(pwd)/build/out/Nightwave.dmg"

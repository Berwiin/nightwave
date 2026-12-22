#!/bin/bash
# Otevre DMG, zkontroluje obsah a spusti aplikaci z nej.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
S=build/snimky; mkdir -p $S
MNT=$(hdiutil attach build/out/Nightwave.dmg -readonly | sed -n 's/.*\(\/Volumes\/.*\)/\1/p' | head -1)
ls -la "$MNT"
[ -d "$MNT/Nightwave.app" ]; [ "$(readlink "$MNT/Applications")" = /Applications ]; [ -f "$MNT/.DS_Store" ]
open "$MNT"; sleep 6; screencapture -x $S/dmg.png || true
# Jako uzivatel: pretahnout do Aplikaci a spustit.
rm -rf /Applications/Nightwave.app; cp -R "$MNT/Nightwave.app" /Applications/
lipo -archs /Applications/Nightwave.app/Contents/MacOS/Nightwave
codesign --verify --deep --strict /Applications/Nightwave.app
hdiutil detach "$MNT" || true
open /Applications/Nightwave.app; sleep 12
screencapture -x $S/aplikace.png || true
pgrep -x Nightwave
ls ~/Music/Nightwave
pkill -x Nightwave

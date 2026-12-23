#!/bin/bash
# Zabali aplikaci do DMG:  scripts/make_dmg.sh Nightwave.app Nightwave.dmg
# Rozlozeni okna zapisuje dmgbuild primo do obrazu, Finder k tomu neni potreba.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
APP=$1; OUT=$2
mkdir -p "$(dirname "$OUT")" build
rm -f "$OUT"
codesign --verify --deep --strict "$APP"
tiffutil -cathidpicheck platform/macos/dmg.png platform/macos/dmg@2x.png -out build/dmg.tiff >/dev/null
if [ ! -x build/dmgvenv/bin/dmgbuild ]; then
  python3 -m venv build/dmgvenv
  build/dmgvenv/bin/pip install --quiet dmgbuild
fi
build/dmgvenv/bin/dmgbuild -s platform/macos/dmg_settings.py -D app="$APP" Nightwave "$OUT"
hdiutil verify "$OUT" >/dev/null

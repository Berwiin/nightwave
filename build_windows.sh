#!/bin/bash
# Sestavi Nightwave pro Windows 10 a 11 (spustit v Git Bash na Windows,
# potrebuje Visual Studio s "Desktop development with C++").
set -euo pipefail
cd "$(dirname "$0")"
bash scripts/prepare.sh windows
flutter build windows --release
OUT=build/out/Nightwave
rm -rf "$OUT" build/out/Nightwave-Windows.zip
mkdir -p "$OUT"
cp -R build/windows/x64/runner/Release/. "$OUT/"
# Knihovny Visual C++, aby aplikace sla spustit i na cistem pocitaci.
VS=$("/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' -property installationPath | tr -d '\r')
CRT=$(find "$(cygpath "$VS")/VC/Redist/MSVC" -type d -path '*x64/Microsoft.VC*.CRT' | sort | tail -1)
cp "$CRT"/{msvcp140,vcruntime140,vcruntime140_1}.dll "$OUT/"
powershell -NoProfile -Command "Compress-Archive -Path 'build/out/Nightwave' -DestinationPath 'build/out/Nightwave-Windows.zip' -Force"
echo "Hotovo: $(pwd)/build/out/Nightwave-Windows.zip"

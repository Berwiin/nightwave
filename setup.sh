#!/bin/bash
# Pripravi iOS projekt: vygeneruje Xcode projekt v ios/, nastavi Info.plist,
# ikonu a stahne balicky. Spust jednou po rozbaleni:  ./setup.sh
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter neni nainstalovany. Nainstaluj ho:  brew install --cask flutter"
  exit 1
fi
if ! command -v pod >/dev/null 2>&1; then
  echo "Chybi CocoaPods. Nainstaluj:  brew install cocoapods"
  exit 1
fi

echo "==> Generuji platformni slozky (existujici soubory se neprepisuji)"
# Slozka ios/ v repozitari je (ikony, zive aktivity), ale bez Xcode projektu.
if [ ! -d ios/Runner.xcodeproj ]; then
  flutter create --platforms=ios --org cz.wave --project-name nightwave .
fi
# Vychozi test z sablony odkazuje na neexistujici MyApp.
if [ -f test/widget_test.dart ] && grep -q "MyApp" test/widget_test.dart; then
  rm test/widget_test.dart
fi

PLIST=ios/Runner/Info.plist
PB=/usr/libexec/PlistBuddy
setp() { $PB -c "Delete :$1" "$PLIST" >/dev/null 2>&1 || true; $PB -c "Add :$1 $2 $3" "$PLIST"; }

echo "==> Nastavuji Info.plist"
$PB -c "Delete :UIBackgroundModes" "$PLIST" >/dev/null 2>&1 || true
$PB -c "Add :UIBackgroundModes array" "$PLIST"
$PB -c "Add :UIBackgroundModes:0 string audio" "$PLIST"
setp UIFileSharingEnabled bool true
setp LSSupportsOpeningDocumentsInPlace bool true
# Vzhled se ridi telefonem (skin si aplikace vybira sama)
$PB -c "Delete :UIUserInterfaceStyle" "$PLIST" >/dev/null 2>&1 || true
setp CFBundleDisplayName string Nightwave
# Jazyky aplikace, podle toho se ridi i okna systemu.
$PB -c "Delete :CFBundleLocalizations" "$PLIST" >/dev/null 2>&1 || true
$PB -c "Add :CFBundleLocalizations array" -c "Add :CFBundleLocalizations:0 string cs" -c "Add :CFBundleLocalizations:1 string en" -c "Add :CFBundleLocalizations:2 string de" -c "Add :CFBundleLocalizations:3 string es" -c "Add :CFBundleLocalizations:4 string fr" -c "Add :CFBundleLocalizations:5 string it" -c "Add :CFBundleLocalizations:6 string pl" -c "Add :CFBundleLocalizations:7 string sk" -c "Add :CFBundleLocalizations:8 string zh-Hans" "$PLIST"
setp UIStatusBarStyle string UIStatusBarStyleLightContent
setp UIViewControllerBasedStatusBarAppearance bool true
$PB -c "Delete :UISupportedInterfaceOrientations" "$PLIST" >/dev/null 2>&1 || true
$PB -c "Add :UISupportedInterfaceOrientations array" "$PLIST"
$PB -c "Add :UISupportedInterfaceOrientations:0 string UIInterfaceOrientationPortrait" "$PLIST"

echo "==> Minimalni iOS 15"
sed -i '' -E 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9]+\.[0-9]+;/IPHONEOS_DEPLOYMENT_TARGET = 15.0;/g' ios/Runner.xcodeproj/project.pbxproj

echo "==> Ikona aplikace"
ICONSET=ios/Runner/Assets.xcassets/AppIcon.appiconset
if [ -d "$ICONSET" ] && [ -f assets/icon/icon_1024.png ]; then
  for f in "$ICONSET"/*.png; do
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/ {print $2}')
    sips -z "$w" "$w" assets/icon/icon_1024.png --out "$f" >/dev/null
  done
fi

echo "==> Stahuji balicky"
flutter pub get
flutter build ios --config-only --no-codesign || true
if [ -f ios/Podfile ]; then
  sed -i '' -E "s/^#? *platform :ios, '[0-9.]+'/platform :ios, '15.0'/" ios/Podfile
  (cd ios && pod install)
fi

echo ""
echo "Hotovo. Dal:"
echo "  * spusteni v telefonu pres Xcode:  open ios/Runner.xcworkspace"
echo "  * nebo IPA pro SideStore:           ./build_ipa.sh"

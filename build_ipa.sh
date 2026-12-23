#!/bin/bash
# Sestavi nepodepsanou IPA pro SideStore (SideStore ji podepise sam).
set -euo pipefail
cd "$(dirname "$0")"

# Po stazeni z GitHubu Xcode projekt jeste neni, vyrobi ho setup.sh.
[ -d ios/Runner.xcodeproj ] || ./setup.sh

# Alternativni ikony (vyber ikony v nastaveni aplikace): Xcode je musi pribalit.
PBX=ios/Runner.xcodeproj/project.pbxproj
if ! grep -q "ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS" "$PBX"; then
  perl -0pi -e 's/(ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;)/$1\n\t\t\t\tASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES;/g' "$PBX"
fi

# Kod aplikace (bundle ID). Testy a rozsireni dostanou stejny zaklad.
APP_ID=cz.wave.nightwave
perl -pi -e '
  if (/PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);/) {
    my $v = $1; $v =~ s/"//g;
    my $new = $v =~ /\.RunnerTests$/ ? "'"$APP_ID"'.RunnerTests"
            : $v =~ /\.NightwaveLive$/ ? "'"$APP_ID"'.NightwaveLive"
            : "'"$APP_ID"'";
    s/PRODUCT_BUNDLE_IDENTIFIER = [^;]+;/PRODUCT_BUNDLE_IDENTIFIER = $new;/;
  }
' "$PBX"

# Zive aktivity (prehravani s ovladanim, prubeh zmenseni) na zamcene obrazovce
# a v Dynamic Islandu. Caste aktualizace kvuli vizualizeru.
PB=/usr/libexec/PlistBuddy
for KEY in NSSupportsLiveActivities NSSupportsLiveActivitiesFrequentUpdates; do
  $PB -c "Set :$KEY true" ios/Runner/Info.plist 2>/dev/null \
    || $PB -c "Add :$KEY bool true" ios/Runner/Info.plist
done
# Verze rozsireni musi sedet s aplikaci.
VER=$(grep -E '^version:' pubspec.yaml | awk '{print $2}')
$PB -c "Set :CFBundleShortVersionString ${VER%%+*}" ios/NightwaveLive/Info.plist
$PB -c "Set :CFBundleVersion ${VER##*+}" ios/NightwaveLive/Info.plist

# Ruby s knihovnou xcodeproj: bud systemova, nebo ta, kterou pouziva CocoaPods z Homebrew.
xcodeproj_ruby() {
  if ruby -e "require 'xcodeproj'" >/dev/null 2>&1; then
    ruby "$1"
    return
  fi
  local pod_bin real libexec rb
  pod_bin=$(command -v pod) || return 1
  real=$(readlink -f "$pod_bin" 2>/dev/null || echo "$pod_bin")
  libexec=$(grep -o '/[^" ]*libexec' "$real" | head -1)
  [ -n "$libexec" ] && [ -f "$libexec/bin/pod" ] || return 1
  rb=$(head -1 "$libexec/bin/pod" | sed 's/^#!//' | awk '{print $1}')
  case "$rb" in *env) rb=ruby ;; esac
  # Jako samotny prikaz pod: jen GEM_HOME, at Ruby vidi i sve vlastni knihovny (rexml).
  env -u GEM_PATH GEM_HOME="$libexec" "$rb" "$1"
}
xcodeproj_ruby scripts/add_live_activity.rb \
  || echo "Varovani: zive aktivity se nepodarilo pridat, aplikace se sestavi bez nich."

# --split-debug-info: ladici symboly zvlast, aplikace je mensi
flutter build ios --release --no-codesign --split-debug-info=build/debug-info

rm -rf build/ipa
mkdir -p build/ipa/Payload
cp -R build/ios/iphoneos/Runner.app build/ipa/Payload/
(cd build/ipa && zip -qry Nightwave.ipa Payload)

echo ""
echo "IPA je tady: $(pwd)/build/ipa/Nightwave.ipa"
echo "Posli si ji do iPhonu (AirDrop nebo iCloud) a otevri v SideStore."

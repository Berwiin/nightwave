#!/bin/bash
# Pripravi slozku projektu pro jeden system: android, macos nebo windows.
# Slozky v repozitari nejsou, pokazde se vyrobi znovu z sablony Flutteru
# a doplni se do nich soubory z platform/. (iPhone pripravuje setup.sh.)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
P=${1:?pouziti: scripts/prepare.sh android|macos|windows}

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter neni nainstalovany: https://docs.flutter.dev/get-started/install"
  exit 1
fi
rm -rf "$P"
flutter create --platforms="$P" --org cz.wave --project-name nightwave .
if [ -f test/widget_test.dart ] && grep -q "MyApp" test/widget_test.dart; then rm test/widget_test.dart; fi

# Zmena v souboru, ktera se musi povest (kdyby se sablona Flutteru zmenila).
need() { grep -q -- "$2" "$1" || { echo "CHYBA: v $1 chybi \"$2\""; exit 1; }; }

case "$P" in
android)
  M=android/app/src/main
  rm -rf $M/res/mipmap-*
  cp -R platform/android/res/. $M/res/
  cp platform/android/AndroidManifest.xml $M/AndroidManifest.xml
  # Zkusebni verze (flutter run, testy) se spousti primo, ne pres ikonu.
  cat > android/app/src/debug/AndroidManifest.xml <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <application>
        <activity android:name="com.ryanheise.audioservice.AudioServiceActivity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
XML
  G=android/app/build.gradle.kts
  perl -pi -e 's/minSdk\s*=\s*flutter\.minSdkVersion/minSdk = 24/' $G
  # Podpis: verze ke stazeni se podepisuje vlastnim klicem, ktery v repozitari
  # neni (cesta v NW_KEYSTORE, heslo v NW_KEYSTORE_PASSWORD). Bez nej se pouzije
  # zkusebni klic tohoto pocitace.
  if [ -n "${NW_KEYSTORE:-}" ]; then
    cp "$NW_KEYSTORE" android/app/nightwave.jks
    perl -0pi -e 's/(\n    buildTypes \{)/\n    signingConfigs {\n        getByName("debug") {\n            storeFile = file("nightwave.jks")\n            storePassword = System.getenv("NW_KEYSTORE_PASSWORD")\n            keyAlias = "nightwave"\n            keyPassword = System.getenv("NW_KEYSTORE_PASSWORD")\n        }\n    }\n$1/' $G
    need $G 'nightwave.jks'
  fi
  need $G 'minSdk = 24'; need $G '"cz.wave.nightwave"'
  # Starsi balicky maji nizke compileSdk.
  R=android/build.gradle.kts
  cat > $R.tmp <<'KTS'
subprojects {
    afterEvaluate {
        extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)?.let {
            if ((it.compileSdk ?: 0) < 36) it.compileSdk = 36
            it.lint.checkReleaseBuilds = false
        }
    }
}

KTS
  cat $R >> $R.tmp && mv $R.tmp $R
  ;;
macos)
  C=macos/Runner/Configs/AppInfo.xcconfig
  perl -pi -e 's/^PRODUCT_NAME = .*/PRODUCT_NAME = Nightwave/; s/^PRODUCT_BUNDLE_IDENTIFIER = .*/PRODUCT_BUNDLE_IDENTIFIER = cz.wave.nightwave/' $C
  need $C 'PRODUCT_NAME = Nightwave'
  # Bez sandboxu: hudba je ve slozce Hudba/Nightwave, ne schovana v kontejneru.
  for E in macos/Runner/DebugProfile.entitlements macos/Runner/Release.entitlements; do
    /usr/libexec/PlistBuddy -c "Set :com.apple.security.app-sandbox false" $E
  done
  PL=macos/Runner/Info.plist
  setp() { /usr/libexec/PlistBuddy -c "Delete :$1" $PL >/dev/null 2>&1 || true; /usr/libexec/PlistBuddy -c "Add :$1 $2 $3" $PL; }
  setp CFBundleDisplayName string Nightwave
  setp LSApplicationCategoryType string public.app-category.music
  setp CFBundleLocalizations array ""
  /usr/libexec/PlistBuddy -c "Add :CFBundleLocalizations:0 string cs" -c "Add :CFBundleLocalizations:1 string en" -c "Add :CFBundleLocalizations:2 string de" -c "Add :CFBundleLocalizations:3 string es" -c "Add :CFBundleLocalizations:4 string fr" -c "Add :CFBundleLocalizations:5 string it" -c "Add :CFBundleLocalizations:6 string pl" -c "Add :CFBundleLocalizations:7 string sk" -c "Add :CFBundleLocalizations:8 string zh-Hans" $PL
  perl -pi -e 's/MACOSX_DEPLOYMENT_TARGET = 1\d\.\d+;/MACOSX_DEPLOYMENT_TARGET = 11.0;/g' macos/Runner.xcodeproj/project.pbxproj
  rm -rf macos/Runner/Assets.xcassets/AppIcon.appiconset
  cp -R platform/macos/AppIcon.appiconset macos/Runner/Assets.xcassets/
  # Okno na sirku, poloha a velikost se pamatuje.
  W=macos/Runner/MainFlutterWindow.swift
  perl -0pi -e 's/(self\.setFrame\(windowFrame, display: true\))/$1\n    let area = NSScreen.main?.visibleFrame ?? windowFrame\n    let wide = min(1320, area.width - 60)\n    let tall = min(840, area.height - 60)\n    self.setContentSize(NSSize(width: wide, height: tall))\n    self.contentMinSize = NSSize(width: 360, height: 560)\n    self.title = "Nightwave"\n    self.center()\n    self.setFrameAutosaveName("Nightwave")/' $W
  need $W 'setFrameAutosaveName'
  flutter pub get
  if [ -f macos/Podfile ]; then perl -pi -e "s/^#?\s*platform :osx.*/platform :osx, '11.0'/" macos/Podfile; fi
  ;;
windows)
  perl -pi -e 's/set\(BINARY_NAME "[^"]*"\)/set(BINARY_NAME "Nightwave")/' windows/CMakeLists.txt
  need windows/CMakeLists.txt 'BINARY_NAME "Nightwave"'
  cp platform/windows/app_icon.ico windows/runner/resources/app_icon.ico
  RC=windows/runner/Runner.rc
  perl -pi -e 's/"nightwave\.exe"/"Nightwave.exe"/g; s/"nightwave"/"Nightwave"/g; s/"cz\.wave"/"Nightwave"/g' $RC
  # Okno na sirku uprostred obrazovky, i na malem notebooku cele.
  MC=windows/runner/main.cpp
  perl -pi -e 's/L"nightwave"/L"Nightwave"/' $MC
  perl -0pi -e 's/  Win32Window::Point origin\([^)]*\);\s*Win32Window::Size size\([^)]*\);/  RECT area = {0, 0, 1920, 1040};\n  ::SystemParametersInfoW(SPI_GETWORKAREA, 0, &area, 0);\n  const double scale = ::GetDpiForSystem() \/ 96.0;\n  const double area_w = (area.right - area.left) \/ scale;\n  const double area_h = (area.bottom - area.top) \/ scale;\n  const double win_h = area_h - 40 < 860 ? area_h - 40 : 860;\n  const double win_w = area_w - 40 < 1340 ? area_w - 40 : 1340;\n  Win32Window::Point origin(\n      static_cast<unsigned int>(area.left \/ scale + (area_w - win_w) \/ 2),\n      static_cast<unsigned int>(area.top \/ scale + (area_h - win_h) \/ 2));\n  Win32Window::Size size(static_cast<unsigned int>(win_w),\n                         static_cast<unsigned int>(win_h));/' $MC
  need $MC 'SPI_GETWORKAREA'; need $MC 'L"Nightwave"'
  ;;
*) echo "Neznamy system: $P"; exit 1 ;;
esac
flutter pub get

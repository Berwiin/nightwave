#!/bin/bash
# Test na spustenem emulatoru: cela aplikace a pak hotove APK.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
S=build/snimky; mkdir -p $S
adb logcat -c || true
flutter test integration_test/app_test.dart -d emulator-5554 --dart-define=SHOTS=/sdcard/Pictures/nw
R=$?
adb pull /sdcard/Pictures/nw $S/ || true
adb logcat -d > $S/logcat_test.txt
grep -E "FATAL|AndroidRuntime|nightwave.*(Error|Exception)" $S/logcat_test.txt | head -40
[ $R = 0 ] || exit $R

# Hotove APK tak, jak si ho uzivatel nainstaluje.
adb uninstall cz.wave.nightwave >/dev/null 2>&1
unzip -l build/out/Nightwave.apk | grep -E "lib/.*/libflutter.so"
adb install build/out/Nightwave.apk || { echo "APK nejde na x86 emulator, jen test vyse"; exit 0; }
adb logcat -c
adb shell monkey -p cz.wave.nightwave -c android.intent.category.LAUNCHER 1
sleep 12
adb exec-out screencap -p > $S/apk_start.png
adb shell pidof cz.wave.nightwave || { adb logcat -d | grep -A30 FATAL | head -60; exit 1; }

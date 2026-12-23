#!/bin/bash
# Test na spustenem emulatoru. Zkusebni APK s testem je uz sestavene, tady se
# jen nainstaluje a spusti (Gradle vedle emulatoru by zabral vsechnu pamet).
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
S=build/snimky; mkdir -p $S
# Kdyz emulator spadne, adb by jinak cekal donekonecna.
ADB=$(which adb)
adb() { command timeout 60 "$ADB" "$@"; }
adb shell wm size 720x1600; adb shell wm density 280
adb shell settings put global window_animation_scale 0
# Hotove APK tak, jak si ho uzivatel nainstaluje.
adb install build/x64/app-release.apk || exit 1
adb logcat -c
adb shell monkey -p cz.wave.nightwave -c android.intent.category.LAUNCHER 1
sleep 25
adb exec-out screencap -p > $S/apk_start.png
adb shell pidof cz.wave.nightwave || { adb logcat -d | grep -A30 FATAL | head -60; exit 1; }
echo OSTRE APK BEZI
adb uninstall cz.wave.nightwave

adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell appops set cz.wave.nightwave MANAGE_EXTERNAL_STORAGE deny
adb logcat -c
# Log se uklada prubezne, at je videt i posledni chvile pred pripadnym padem.
"$ADB" logcat -v time > $S/logcat.txt 2>&1 &
adb shell am start -n cz.wave.nightwave/com.ryanheise.audioservice.AudioServiceActivity
R=1
for i in $(seq 1 150); do
  sleep 5
  grep -a flutter $S/logcat.txt > $S/test.txt
  if grep -q "VSE V PORADKU" $S/test.txt; then
    R=0; sleep 20; grep -a flutter $S/logcat.txt > $S/test.txt
    grep -q "LESKLE V PORADKU" $S/test.txt || echo "::warning::Emulator neustal vzhled Chrom nebo Liquid Glass"
    break
  fi
  if grep -qE "Some tests failed|EXCEPTION CAUGHT BY FLUTTER TEST" $S/test.txt; then sleep 3; break; fi
  if ! adb shell pidof cz.wave.nightwave >/dev/null; then echo "Aplikace uz nebezi"; break; fi
  [ $((i % 6)) = 0 ] && { tail -1 $S/test.txt; adb pull /sdcard/Pictures/nw $S/ >/dev/null 2>&1; }
  adb get-state >/dev/null 2>&1 || { echo 'Emulator spadl'; tail -5 $S/test.txt; free -m; break; }
done
grep -a flutter $S/logcat.txt | cut -c1-300 | tail -150
[ $R = 0 ] || { echo '--- konec logu'; tail -40 $S/logcat.txt | cut -c1-240; echo '--- pamet serveru'; free -m; sudo dmesg | grep -iE 'oom|killed|segfault|trap' | tail -8; }
grep -E "FATAL|AndroidRuntime" -A12 $S/logcat.txt | head -60
adb exec-out screencap -p > $S/konec.png
adb shell cmd statusbar expand-notifications; sleep 3; adb exec-out screencap -p > $S/oznameni.png
adb pull /sdcard/Pictures/nw $S/ || true
[ $R = 0 ] || exit 1

#!/bin/bash
# Kratke zkusebni skladby pro testy (potrebuje ffmpeg). Vysledek: assets/test/
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
O=assets/test; rm -rf $O; mkdir -p $O
ff() { ffmpeg -v error -nostdin -y "$@"; }
ff -f lavfi -i "testsrc2=s=300x300:d=0.04" -frames:v 1 $O/cover.jpg
# Hudba: rytmicky pulzujici tony se sumem, 24 s.
tone() { echo "aevalsrc='0.5*sin(2*PI*$1*t)*exp(-6*mod(t,0.5))+0.25*sin(2*PI*$2*t)+0.05*(random(0)-0.5)|0.5*sin(2*PI*$1*t)*exp(-6*mod(t,0.5))+0.2*sin(2*PI*$3*t)':s=44100:d=$4"; }
ff -f lavfi -i "$(tone 80 880 1760 24)" -i $O/cover.jpg -map 0 -map 1 -c:a libmp3lame -b:a 320k -c:v mjpeg -disposition:v attached_pic -id3v2_version 3 \
  -metadata title="Ranní vlna" -metadata artist="Test FM" -metadata album="Fixture" $O/a.mp3
ff -f lavfi -i "$(tone 60 440 3300 24)" -i $O/cover.jpg -map 0 -map 1 -c:a flac -sample_fmt s16 -c:v mjpeg -disposition:v attached_pic \
  -metadata title="Noční FLAC" -metadata artist="Test FM" $O/b.flac
ff -f lavfi -i "$(tone 100 660 2200 24)" -c:a aac -b:a 256k -metadata title="Odpolední M4A" -metadata artist="Test FM" $O/c.m4a
ff -f lavfi -i "$(tone 70 520 1500 14)" -c:a libmp3lame -b:a 192k $O/song1.mp3
ff -f lavfi -i "$(tone 90 700 1900 14)" -c:a libmp3lame -b:a 192k $O/song2.mp3
ff -f lavfi -i "$(tone 300 900 900 3)" -c:a libmp3lame -b:a 128k $O/ident.mp3
ff -f lavfi -i "$(tone 200 300 400 20)" -c:a libmp3lame -b:a 192k -metadata title="Kapitola první" $O/k1.mp3
ff -f lavfi -i "$(tone 220 330 440 20)" -c:a aac -b:a 160k -f ipod $O/k2.m4b
grep -q 'assets/test/' pubspec.yaml || perl -pi -e 's{^(    - assets/logo/logo_radio.png)}{    - assets/test/\n$1}' pubspec.yaml
ls -la $O

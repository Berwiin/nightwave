<div align="center">

# Nightwave FM

**Your music as a radio that keeps broadcasting even when you are not listening.**
For iPhone, Android, Mac and Windows. No account, no ads, no internet.

<img src="docs/img/uvod.webp" width="100%" alt="Nightwave FM playing on a computer and on a phone">

### [Download](https://github.com/Berwiin/nightwave/releases) &nbsp;|&nbsp; [Česky](README.cs.md) &nbsp;|&nbsp; [Visualizations](#visualizations) &nbsp;|&nbsp; [Build](#build-from-source) &nbsp;|&nbsp; [Support](https://ko-fi.com/martinfilip)

</div>

Nightwave FM turns your own MP3, FLAC and M4A files into a radio. Every file is a station that runs on real time. Tune in and you land in the middle. Come back five minutes later and the station is five minutes further.

Everything plays from your device.

## Features

| | |
|---|---|
| 📻 **Live stations** | Tuning noise like an old radio, frequencies, five presets and an ON AIR lamp. |
| 🎙️ **Mixed stations** | A folder of songs, idents and DJ clips mixes itself into an endless broadcast. |
| 📚 **Audiobooks** | Remembers the chapter and position in every book. Speed from 0.5× to 3× with a slider. |
| 🌀 **Visualizations** | Effects in the spirit of classic players that react to the music, blend together and go full screen. |
| 🎨 **11 themes and 12 icons** | From dark retro through polished chrome and glass to a pocket console. |
| 💾 **Save space** | Shrinks music and books right in the app and keeps titles and covers. |

## Visualizations

<p align="center"><img src="docs/img/efekty.webp" alt="Effects reacting to music" width="460"></p>

<p align="center"><img src="docs/img/vizualizery.webp" alt="Nine visualizers moving to the same song" width="100%"></p>

Audio is analyzed into 16 bands ahead of time, so the effects follow exactly what is playing. The panel adds 14 classic visualizers: bars, needles, oscilloscope, cassette, flames and more.

<img src="docs/img/pc_efekt.webp" alt="Visualization in the desktop window" width="100%">

## On a computer

The wide window has folders on the left, stations or chapters in the middle and a control deck at the bottom. Just drop files or whole folders into it. A narrow window turns into a mini player.

<img src="docs/img/pc_knihy.webp" alt="Audiobooks on a computer" width="100%">

| Key | Action |
|---|---|
| Space | play or pause |
| ← → | previous and next station, in a book 10 s back and 30 s forward |
| ↑ ↓ | volume |
| 1 to 5 | presets |
| Esc | leave full screen |

## On a phone

<img src="docs/img/telefon.webp" alt="Radio, effects, audiobook and reading speed" width="100%">

Plays in the background and on the lock screen. The iPhone also gets a Live Activity with a visualizer in the Dynamic Island.

## Themes

<img src="docs/img/vzhledy.webp" alt="Six of eleven themes" width="100%">

The theme can follow light and dark mode. Chrome and glass shine as you tilt the phone or move the mouse.

## Install

Ready builds are under **Releases**.

| System | File | How |
|---|---|---|
| Windows 10 and 11 | `Nightwave-Windows.zip` | Unzip and run `Nightwave.exe`. If SmartScreen appears: More info, Run anyway. |
| macOS 11 or newer | `Nightwave.dmg` | Open it and drag the app to Applications. On first launch allow it in Settings, Privacy & Security, Open Anyway. |
| Android 7 or newer | `Nightwave.apk` | Coming in a moment. Open it on the phone and allow installing from this source. |
| iPhone | `Nightwave.ipa` | Install with SideStore or AltStore. |

The apps are not signed with a paid certificate, so the system asks on first launch. The app speaks Czech and English and follows the system language.

## Where the music goes

Create folders inside `Nightwave/Rádia` (radio) and `Nightwave/Audioknihy` (audiobooks). Each folder is a group of stations or a book, each file is a station or a chapter. A subfolder with songs and a `DJ & Idents` folder becomes a mixed station. On a computer the `Nightwave` folder is in Music, on an iPhone in the Files app, on Android in the phone storage.

MP3, FLAC, M4A, M4B, AAC and WAV are supported.

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install), plus Xcode and CocoaPods for iPhone and Mac.

```bash
./build_ipa.sh       # iPhone
./build_apk.sh       # Android
./build_macos.sh     # macOS
./build_windows.sh   # Windows (in Git Bash)
```

Fonts are licensed under the SIL Open Font License, see `assets/fonts`. Covers and names in the screenshots are made up for the demo.

## Support the project

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="docs/img/kofi.svg" width="760" alt="This project runs on coffee. Support it on Ko-fi, ko-fi.com/martinfilip"></a></p>

<p align="center">Click the picture or point your phone at the code.</p>

<h3 align="center"><a href="https://github.com/Berwiin/nightwave/stargazers">★</a> &nbsp;A star on GitHub helps too.</h3>

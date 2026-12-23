<div align="center">

# Nightwave FM

**Your songs as a radio that never stops broadcasting, and a player for audiobooks you downloaded.**
For iPhone, Android, Mac and Windows. No account, no ads, no internet.

<a href="https://github.com/Berwiin/nightwave/releases/latest/download/Nightwave.ipa"><img src="docs/img/en/stahnout_ios.svg" width="205" alt="Download for iOS"></a>
<a href="https://github.com/Berwiin/nightwave/releases/latest/download/Nightwave.dmg"><img src="docs/img/en/stahnout_macos.svg" width="205" alt="Download for macOS"></a>
<a href="https://github.com/Berwiin/nightwave/releases/latest/download/Nightwave.apk"><img src="docs/img/en/stahnout_android.svg" width="205" alt="Download for Android"></a>
<a href="https://github.com/Berwiin/nightwave/releases/latest/download/Nightwave-Windows.zip"><img src="docs/img/en/stahnout_windows.svg" width="205" alt="Download for Windows"></a>

<img src="docs/img/en/uvod.webp" width="100%" alt="Nightwave FM playing on a computer and on a phone">

### [Česky](README.cs.md) &nbsp;|&nbsp; [Radio and audiobooks](#two-players-in-one) &nbsp;|&nbsp; [Visualizations](#visualizations) &nbsp;|&nbsp; [Install](#install) &nbsp;|&nbsp; [All versions](https://github.com/Berwiin/nightwave/releases) &nbsp;|&nbsp; [Support](https://ko-fi.com/martinfilip)

</div>

Nightwave FM turns your own MP3, FLAC and M4A songs into a radio. Every file is a station that runs on real time. Tune in and you land in the middle. Come back five minutes later and the station is five minutes further.

Everything plays from your device.

## Two players in one

**Songs first.** Copy your music in and every song or long mix becomes a live station. A whole folder can play as one endless station.

<img src="docs/img/en/radio.webp" alt="Songs playing as live radio stations on a computer and on a phone" width="100%">

**Audiobooks from the internet too.** Downloaded a book as MP3, M4B or M4A? Give it a folder and listen. Every book keeps its chapter and position, so the radio and your reading never get in each other's way.

<img src="docs/img/en/knihy.webp" alt="An audiobook with chapters and reading speed on a computer and on a phone" width="100%">

## Features

| | |
|---|---|
| 📻 **Live stations** | Tuning noise like an old radio, frequencies, five presets and an ON AIR lamp. The noise can be turned down or off. |
| 🎙️ **Mixed stations** | A folder of songs, idents and DJ clips mixes itself into an endless broadcast. |
| 📚 **Audiobooks** | Remembers the chapter and position in every book. Speed from 0.5× to 3× with a slider. |
| 🌀 **Visualizations** | Effects in the spirit of classic players that react to the music, blend together and go full screen. |
| 🎨 **11 themes and 12 icons** | From dark retro through polished chrome and glass to a pocket console. |
| 💾 **Save space** | Shrinks music and books right in the app and keeps titles and covers. |
| 🌍 **9 languages** | English, Čeština, Deutsch, Español, Français, Italiano, Polski, Slovenčina and 简体中文. Follows the system or your choice in settings. |

## Visualizations

<p align="center"><img src="docs/img/en/efekty.webp" alt="Effects reacting to music" width="460"></p>

<p align="center"><img src="docs/img/en/vizualizery.webp" alt="Nine visualizers moving to the same song" width="100%"></p>

Audio is analyzed into 16 bands ahead of time, so the effects follow exactly what is playing. The panel adds 14 classic visualizers: bars, needles, oscilloscope, cassette, flames and more.

<img src="docs/img/en/pc_efekt.webp" alt="Visualization in the desktop window" width="100%">

## On a computer

The wide window has folders on the left, stations or chapters in the middle and a control deck at the bottom. Just drop files or whole folders into it. A narrow window turns into a mini player.

<img src="docs/img/en/pc_knihy.webp" alt="Audiobooks on a computer" width="100%">

| Key | Action |
|---|---|
| Space | play or pause |
| ← → | previous and next station, in a book 10 s back and 30 s forward |
| ↑ ↓ | volume |
| 1 to 5 | presets |
| Esc | leave full screen |

## On a phone

<img src="docs/img/en/telefon.webp" alt="Radio, effects, audiobook and reading speed" width="100%">

Plays in the background and on the lock screen. The iPhone also gets a Live Activity with a visualizer in the Dynamic Island.

## Themes

<img src="docs/img/en/vzhledy.webp" alt="Six of eleven themes" width="100%">

<table><tr>
<td><img src="docs/img/en/pc_chrom.webp" alt="Chrome"></td>
<td><img src="docs/img/en/pc_sklo.webp" alt="Liquid Glass"></td>
</tr></table>

The theme can follow light and dark mode. Chrome and glass shine as you tilt the phone or move the mouse.

## Install

| System | File | How |
|---|---|---|
| iOS 15 or newer | `Nightwave.ipa` | Install with SideStore or AltStore. |
| macOS 11 or newer | `Nightwave.dmg` | Open it and drag the app to Applications. On first launch allow it in Settings, Privacy & Security, Open Anyway. |
| Android 7 or newer | `Nightwave.apk` | Open it on the phone and allow installing from this source. |
| Windows 10 and 11 | `Nightwave-Windows.zip` | Unzip and run `Nightwave.exe`. If SmartScreen appears: More info, Run anyway. |

The apps are not signed with a paid certificate, so the system asks on first launch.

### Updates on iPhone

Add this address as a source in SideStore, AltStore or another store that reads AltStore sources. New versions then show up there by themselves.

```
https://raw.githubusercontent.com/Berwiin/nightwave/main/apps.json
```

## Where the music goes

The app creates its folders on first launch.

```
Nightwave/
  Radio/
    Night Drive/              folder = group of stations
      Neon Coast.mp3          file = station
      Wave FM/                folder with songs = mixed station
        001 - Artist - Song.mp3
        DJ & Idents/          idents and the DJ
        cover.jpg
  Audiobooks/
    The Quiet Forest/         folder = book
      01 The First Footprint.mp3
      cover.jpg
```

On a computer the `Nightwave` folder is in Music, on an iPhone in the Files app and on Android in the phone storage. The station name and cover come from the file tags. With Czech or Slovak the folders are called `Rádia` and `Audioknihy`.

MP3, FLAC, M4A, M4B, AAC and WAV are supported. Copy protected books and songs from stores cannot be played.

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install), plus Xcode and CocoaPods for iPhone and Mac. On Windows use Git Bash.

```bash
./build_ipa.sh       # iPhone     build/ipa/Nightwave.ipa
./build_apk.sh       # Android    build/out/Nightwave.apk
./build_macos.sh     # macOS      build/out/Nightwave.dmg
./build_windows.sh   # Windows    build/out/Nightwave-Windows.zip
```

<details>
<summary>How the project is put together</summary>

```
lib/core/                  library, live broadcast, playback, mixing, shrinking, translations
lib/ui/                    screens, desktop window, themes, visualizations
packages/audio_analyzer/   native audio analysis and conversion (Swift, Java, C++)
packages/call_observer/    call detection on iPhone
platform/                  icons, manifest and settings of each system
integration_test/          test of the whole app and the screenshots for this page
```

The `android`, `macos` and `windows` folders are generated by the build and are not in the repository. A new language is one file in `lib/core/l10n_XX.dart`.
</details>

## Credits

Fonts are licensed under the SIL Open Font License, the license texts are in `assets/fonts`. The look is a tribute to retro radios and players of the nineties. Covers and names in the screenshots are made up for the demo.

## Support the project

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="docs/img/en/kofi.svg" width="760" alt="This project runs on coffee. Support it on Ko-fi, ko-fi.com/martinfilip"></a></p>

<p align="center">Click the picture or point your phone at the code.</p>

<h3 align="center"><a href="https://github.com/Berwiin/nightwave/stargazers">★</a> &nbsp;A star on GitHub helps too.</h3>

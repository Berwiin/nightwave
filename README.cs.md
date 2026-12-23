<div align="center">

# Nightwave FM

**Tvoje hudba jako rádio, které vysílá, i když neposloucháš.**
Pro iPhone, Android, Mac a Windows. Bez účtu, bez reklam, bez internetu.

<img src="docs/img/uvod.webp" width="100%" alt="Nightwave FM hraje na počítači i v telefonu">

### [Stáhnout](https://github.com/Berwiin/nightwave/releases) &nbsp;|&nbsp; [English](README.md) &nbsp;|&nbsp; [Vizualizace](#vizualizace) &nbsp;|&nbsp; [Sestavení](#sestavení-ze-zdrojového-kódu) &nbsp;|&nbsp; [Podpořit](https://ko-fi.com/martinfilip)

</div>

Nightwave FM udělá z tvých vlastních MP3, FLAC a M4A souborů rádio. Každý soubor je stanice a běží podle skutečného času. Když přeladíš, naskočíš doprostřed. Když se vrátíš za pět minut, je stanice o pět minut dál.

Všechno hraje z tvého zařízení.

## Co umí

| | |
|---|---|
| 📻 **Živé stanice** | Přeladění se šumem jako u starého rádia, frekvence, pět předvoleb a kontrolka ON AIR. |
| 🎙️ **Mixovaná rádia** | Složka s písničkami, znělkami a hlasem moderátora se sama míchá v nekonečné vysílání. |
| 📚 **Audioknihy** | U každé knihy si pamatuje kapitolu i místo. Rychlost od 0,5× do 3× posuvníkem. |
| 🌀 **Vizualizace** | Efekty jako ze starých přehrávačů, které reagují na hudbu, prolínají se a jdou přes celou obrazovku. |
| 🎨 **11 vzhledů a 12 ikon** | Od tmavého retra přes lesklý chrom a sklo až po kapesní konzoli. |
| 💾 **Úspora místa** | Zmenší hudbu i knihy přímo v aplikaci a zachová názvy i obaly. |

## Vizualizace

<p align="center"><img src="docs/img/efekty.webp" alt="Efekty reagující na hudbu" width="460"></p>

<p align="center"><img src="docs/img/vizualizery.webp" alt="Devět vizualizérů na jednu písničku" width="100%"></p>

Zvuk se předem rozebere na 16 pásem, takže se efekty hýbou přesně podle toho, co hraje. K tomu je 14 klasických vizualizérů na panelu: sloupce, ručičky, osciloskop, kazeta, plameny a další.

<img src="docs/img/pc_efekt.webp" alt="Vizualizace v okně na počítači" width="100%">

## Na počítači

Okno na šířku má vlevo složky, uprostřed stanice nebo kapitoly a dole ovládací pult. Soubory i celé složky do něj stačí přetáhnout myší. Úzké okno se samo změní v malý přehrávač.

<img src="docs/img/pc_knihy.webp" alt="Audioknihy na počítači" width="100%">

| Klávesa | Co udělá |
|---|---|
| Mezerník | přehrát nebo pauza |
| ← → | předchozí a další stanice, u knihy skok o 10 s zpět a 30 s dopředu |
| ↑ ↓ | hlasitost |
| 1 až 5 | předvolby |
| Esc | konec celé obrazovky |

## V telefonu

<img src="docs/img/telefon.webp" alt="Rádio, efekty, audiokniha a rychlost čtení" width="100%">

Hraje na pozadí i na zamčené obrazovce. iPhone má navíc živou aktivitu s vizualizérem v Dynamic Islandu.

## Vzhledy

<img src="docs/img/vzhledy.webp" alt="Šest z jedenácti vzhledů" width="100%">

<table><tr>
<td><img src="docs/img/pc_chrom.webp" alt="Chrom"></td>
<td><img src="docs/img/pc_sklo.webp" alt="Liquid Glass"></td>
</tr></table>

Vzhled se může přepínat podle světlého a tmavého režimu. Chrom a sklo se lesknou podle náklonu telefonu nebo pohybu myši.

## Instalace

Hotové soubory jsou v části **Releases**.

| Systém | Soubor | Jak na to |
|---|---|---|
| Windows 10 a 11 | `Nightwave-Windows.zip` | Rozbal a spusť `Nightwave.exe`. Když se ozve SmartScreen: Další informace, Přesto spustit. |
| macOS 11 a novější | `Nightwave.dmg` | Otevři a přetáhni do složky Aplikace. Při prvním spuštění povol v Nastavení, Soukromí a zabezpečení, Přesto otevřít. |
| Android 7 a novější | `Nightwave.apk` | Bude tu za chvíli. Otevři v telefonu a povol instalaci z tohoto zdroje. |
| iPhone | `Nightwave.ipa` | Nainstaluj přes SideStore nebo AltStore. |

Aplikace nejsou podepsané placeným certifikátem, proto se systém při prvním spuštění zeptá.

## Kam dát hudbu

```
Nightwave/
  Rádia/
    Noční jízda/              složka = skupina stanic
      Neonové pobřeží.mp3     soubor = stanice
      Vlna FM/                složka s písničkami = mixované rádio
        001 - Interpret - Písnička.mp3
        DJ & Idents/          znělky a moderátor
        cover.jpg
  Audioknihy/
    Tichý les/                složka = kniha
      01 První stopa.mp3
      cover.jpg
```

Na počítači je složka `Nightwave` v Hudbě, na iPhonu v aplikaci Soubory a na Androidu v úložišti telefonu. Název a obal stanice se berou ze značek v souboru.

Umí MP3, FLAC, M4A, M4B, AAC a WAV.

## Sestavení ze zdrojového kódu

Potřebuješ [Flutter](https://docs.flutter.dev/get-started/install), pro iPhone a Mac také Xcode a CocoaPods.

```bash
./build_ipa.sh       # iPhone     build/ipa/Nightwave.ipa
./build_apk.sh       # Android    build/out/Nightwave.apk
./build_macos.sh     # macOS      build/out/Nightwave.dmg
./build_windows.sh   # Windows    build/out/Nightwave-Windows.zip (v Git Bash)
```

<details>
<summary>Jak je projekt poskládaný</summary>

```
lib/core/                  knihovna, živé vysílání, přehrávač, míchání, zmenšení, překlady
lib/ui/                    obrazovky, okno na počítači, vzhledy, vizualizace
packages/audio_analyzer/   nativní rozbor a převod zvuku (Swift, Java, C++)
packages/call_observer/    detekce hovoru na iPhonu
platform/                  ikony, manifest a nastavení jednotlivých systémů
integration_test/          test celé aplikace a focení snímků pro tuhle stránku
```

Složky `android`, `macos` a `windows` se vyrábějí při sestavení, v repozitáři nejsou.
</details>

## Poděkování

Písma jsou pod licencí SIL Open Font License, texty licencí jsou v `assets/fonts`. Vzhled je pocta retro rádiím a přehrávačům z devadesátých let. Obaly a názvy na snímcích jsou vymyšlené pro ukázku.

## Podpoř projekt

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="docs/img/kofi.cs.svg" width="760" alt="Tenhle projekt jede na kafe. Podpoř ho na ko-fi.com/martinfilip"></a></p>

<p align="center">Klikni na obrázek nebo namiř telefon na kód.</p>

<h3 align="center"><a href="https://github.com/Berwiin/nightwave/stargazers">★</a> &nbsp;Hvězdička na GitHubu taky pomůže.</h3>

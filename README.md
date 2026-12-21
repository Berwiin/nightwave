# Nightwave fm

Tvoje vlastní rádio z vlastních MP3 a FLAC souborů. Tmavý retro vzhled inspirovaný Poolsuite FM.

## Jak to funguje

* **Složky** jsou skupiny rádií (třeba Itálie, Noc, Tokio). Vybírají se klepnutím na logo nahoře.
* **Stanice** je jeden soubor ve složce, třeba hodinový mix. Název a obrázek se vezmou z tagů souboru. Když tag chybí, použije se název souboru.
* **Živé vysílání:** všechny stanice hrají pořád dokola podle skutečného času, i když je neposloucháš. Po přepnutí naskočíš doprostřed a když se za 5 minut vrátíš, bude stanice přesně o 5 minut dál. Každá stanice má pevný posun, takže neběží všechny synchronně.
* Přepnutí stanice je plynulý přechod: stará stanice zeslábne do šumu, chvíli se ladí (šest druhů šumu, pokaždé jiný a jinak dlouhý) a nová stanice pomalu vyplave, zatímco šum ještě dozní.
* Po pauze se stanice znovu naladí na aktuální „živý“ čas, jako skutečné rádio.
* Hraje na pozadí, na zamčené obrazovce je obrázek, play, pauza a přepínání stanic.
* Play a pauza jsou jedno velké tlačítko: klepni kamkoli a přepne se. Rozsvícená půlka ukazuje, v jakém stavu rádio je.
* Když ti při poslechu začne někdo volat, ozve se přes rádio brum jako ze starých PC reproduktorů (zkrácený náhodně na začátku, konec vždy celý). Detekce hovoru je ve vlastním pluginu `packages/call_observer`.
* LED stupnice vpravo ovládá hlasitost celého telefonu.
* Dokud rádio nehraje, aplikace nezastavuje hudbu v jiných aplikacích. Ostatní se ztiší až ve chvíli, kdy rádio zapneš.
* Přepínač NORMÁL / NONSTOP vlevo dole na displeji: v režimu nonstop rádio žádná jiná aplikace nezastaví, hraje současně s ní. Pauza funguje normálně. Po telefonním hovoru se rádio samo pustí znovu.
* Vzhled (Tmavý, Světlý, Západ slunce, Chrom, Liquid Glass; Chrom má odlesky, které se plynule hýbou při naklonění telefonu; Liquid Glass je sklo ve stylu Apple s lomem světla na okrajích, vykreslené shaderem `shaders/liquid_glass.frag`) se mění v nastavení pod ozubeným kolem. Buď **podle telefonu** (zvlášť zvolený skin pro světlý a tmavý režim iOS, přepíná se samo), nebo **natrvalo** jeden skin. Když hlasitost změníš tlačítky na boku, stupnice se pohne s ní.

## Audioknihy

* Přepínač vlevo nahoře vedle ozubeného kola přepíná mezi **Rádiem** (tyrkysová) a **Audioknihami** (oranžová).
* Každá kniha je jedna složka v `Na mém iPhonu > Nightwave > Audioknihy`. Kapitoly se řadí podle názvu a čísel, takže „Kapitola 2“ je před „Kapitola 10“.
* Aplikace si u každé knihy pamatuje kapitolu a přesné místo. Po pauze vrátí dvě vteřiny zpátky, aby ses chytil souvislosti.
* Po dohrání kapitoly automaticky pokračuje další.
* Ovládání: velké tlačítko play a pauza, skok 10 s zpět a 30 s dopředu, předchozí a další kapitola, posuvník a rychlost přehrávání (klepni na 1.0×).
* Na zamčené obrazovce jsou skoky 10 a 30 s a posuvník.

## První spuštění na Macu

Potřebuješ Xcode (z App Store), Flutter a CocoaPods:

```bash
brew install --cask flutter
brew install cocoapods
```

Pak v rozbalené složce projektu:

```bash
chmod +x setup.sh build_ipa.sh
./setup.sh
```

Skript vygeneruje iOS projekt, nastaví hraní na pozadí, viditelnost v aplikaci Soubory, tmavý režim a ikonu.

### Varianta A: přímo z Xcode (bezplatný Apple ID, platí 7 dní)

```bash
open ios/Runner.xcworkspace
```

V Xcode vyber Runner > Signing & Capabilities > Team (tvůj Apple ID), připoj iPhone kabelem a dej Run. Pro hraní bez Macu přepni schéma na Release (Product > Scheme > Edit Scheme > Run > Build Configuration).

### Varianta B: IPA pro SideStore

```bash
./build_ipa.sh
```

Vznikne `build/ipa/Nightwave.ipa`. Pošli si ji do iPhonu a otevři v SideStore, ten ji podepíše a bude ji obnovovat jako ostatní aplikace.

## Přidávání rádií

* V aplikaci: ozubené kolo > Nová složka > otevři složku > Přidat rádia. Otevře se výběr z aplikace Soubory a iCloudu.
* Ve velkém: aplikace Soubory > Na mém iPhonu > Nightwave. Jsou tam dvě hlavní složky: **Rádia** (každá podsložka je jedna skupina, každý soubor jedna stanice) a **Audioknihy** (každá podsložka je jedna kniha). Z Macu jde kopírovat i přes Finder (iPhone v postranním panelu > Soubory > Nightwave).
* Název stanice je tag **Title**, obrázek je vložený **cover**. Na Macu je jde nastavit třeba v aplikaci Mp3tag nebo Kid3.

Podporované formáty: MP3, FLAC, M4A, M4B, AAC, WAV.

## Struktura projektu

```
lib/
  main.dart                 start aplikace, audio služba
  core/
    models.dart             Station a RadioFolder
    live_clock.dart         výpočet „živé“ pozice stanice
    library.dart            skenování složek, tagy, obrázky, import
    audio_handler.dart      přehrávač, šum ladění, zamčená obrazovka
    app_controller.dart     stav aplikace, paměť poslední stanice
  ui/
    theme.dart              barvy, fonty, název aplikace (kAppName)
    home_screen.dart        hlavní obrazovka
    sheets.dart             rozbalovací výběr složek a stanic
    library_screen.dart     správa složek a rádií
    widgets/                obrazovka, tlačítka, spektrum, hlasitost
assets/
  fonts/                    pixelové a retro fonty (licence OFL)
  audio/static.wav          šum ladění
  icon/icon_1024.png        ikona
```

Název aplikace se mění v `lib/ui/theme.dart` (konstanty `kAppName` a `kAppScript`) a v `setup.sh` (`CFBundleDisplayName`).

## Android později

Kód je stejný. Až na to dojde, je potřeba upravit `MainActivity` na `AudioServiceActivity` a doplnit službu do `AndroidManifest.xml` podle návodu balíčku audio_service.

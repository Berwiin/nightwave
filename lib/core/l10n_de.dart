/// Nemecky podle ceskych textu.
const deTexts = <String, String>{
  'Název video vizualizace':
      'Name der Videovisualisierung',
  'Název vizualizéru při přepnutí':
      'Name des Visualizers beim Wechsel',
  'Vysvětlení NORMÁL / NONSTOP':
      'Erklärung NORMAL / NONSTOP',
  'Předvolby (uložení, smazání, nápověda)':
      'Speicherplätze (gespeichert, gelöscht, Hinweise)',
  'Přidání souborů do knihovny':
      'Zur Bibliothek hinzugefügte Dateien',
  '{0} · nezačato':
      '{0} · nicht begonnen',
  '{0} · dočteno':
      '{0} · beendet',
  'Kapitola {0} z {1}':
      'Kapitel {0} von {1}',
  'KAPITOLA {0}/{1}':
      'KAPITEL {0}/{1}',
  'LADÍM…':
      'SUCHE…',
  'Zadej název':
      'Namen eingeben',
  'Název obsahuje nepovolený znak':
      'Der Name enthält ein unzulässiges Zeichen',
  'Tento název je rezervovaný':
      'Dieser Name ist reserviert',
  'Složka už existuje':
      'Der Ordner existiert bereits',
  '1 stanice':
      '1 Sender',
  '{0} stanice':
      '{0} Sender',
  '{0} stanic':
      '{0} Sender',
  '1 kapitola':
      '1 Kapitel',
  '{0} kapitoly':
      '{0} Kapitel',
  '{0} kapitol':
      '{0} Kapitel',
  'HE-AAC 64 kb/s, na mluvené slovo ideální':
      'HE-AAC 64 kbit/s, ideal für Sprache',
  'Vysoká':
      'Hoch',
  'AAC 192 kb/s, prakticky stejná':
      'AAC 192 kbit/s, praktisch gleich',
  'Dobrá':
      'Gut',
  'AAC 160 kb/s, rozdíl těžko poznáš':
      'AAC 160 kbit/s, kaum zu unterscheiden',
  'Úsporná':
      'Sparsam',
  'AAC 128 kb/s, dobrá':
      'AAC 128 kbit/s, gut',
  'Malá':
      'Klein',
  'AAC 96 kb/s, na mluvené slovo stačí':
      'AAC 96 kbit/s, reicht für Sprache',
  'Stejná':
      'Gleich',
  'AAC 256 kb/s, k nerozeznání':
      'AAC 256 kbit/s, nicht zu unterscheiden',
  'HE-AAC 64 kb/s, na rádio stačí':
      'HE-AAC 64 kbit/s, reicht fürs Radio',
  'Zastaveno':
      'Angehalten',
  'Hotovo':
      'Fertig',
  'Rádio':
      'Radio',
  'Nightwave':
      'Nightwave',
  'Nightwave Žár':
      'Nightwave Glut',
  'Nightwave Smaragd':
      'Nightwave Smaragd',
  'Nightwave Ledovec':
      'Nightwave Gletscher',
  'Nightwave Soumrak':
      'Nightwave Dämmerung',
  'Nightwave Miami':
      'Nightwave Miami',
  'Nightwave Jantar':
      'Nightwave Bernstein',
  'Nightwave Chrom':
      'Nightwave Chrom',
  'Kontejner rezavý':
      'Rostiger Container',
  'Kontejner modrý':
      'Blauer Container',
  'Kontejner oranžový':
      'Oranger Container',
  'Kontejner zelený':
      'Grüner Container',
  'PŘEJEĎ DO STRANY: DALŠÍ EFEKT · DOLŮ: ZPĚT':
      'SEITLICH WISCHEN: NÄCHSTER EFFEKT · NACH UNTEN: ZURÜCK',
  'PŘETÁHNI DO STRANY: DALŠÍ EFEKT · ESC: ZPĚT':
      'SEITLICH ZIEHEN: NÄCHSTER EFFEKT · ESC: ZURÜCK',
  'Zahřívám elektronky…':
      'Die Röhren werden warm…',
  'Přidat knihy':
      'Bücher hinzufügen',
  'Přidat rádia':
      'Sender hinzufügen',
  'Nonstop: rádio hraje dál, i když pustíš hudbu v jiné aplikaci':
      'Nonstop: Das Radio spielt weiter, auch wenn du Musik in einer anderen App startest',
  'Normál: jiná hudební aplikace rádio zastaví':
      'Normal: Eine andere Musik-App stoppt das Radio',
  'Kanál: ':
      'Kanal: ',
  'Žádná stanice':
      'Kein Sender',
  'FM {0} · ladím…':
      'FM {0} · Suche…',
  'Vizualizér: {0}':
      'Visualizer: {0}',
  'Podrž tlačítko a uloží se sem právě naladěná stanice':
      'Taste halten, um den aktuellen Sender hier zu speichern',
  'Nejdřív nalaď stanici':
      'Zuerst einen Sender einstellen',
  'Uloženo na předvolbu {0}':
      'Auf Platz {0} gespeichert',
  'Předvolba {0} vymazána':
      'Platz {0} gelöscht',
  'KAPITOLA':
      'KAPITEL',
  'ŽÁDNÁ KNIHA':
      'KEIN BUCH',
  'PRÁZDNÁ KNIHA':
      'LEERES BUCH',
  'Klepni a přidej audioknihu':
      'Tippen, um ein Hörbuch hinzuzufügen',
  'Klepni a přidej kapitoly':
      'Tippen, um Kapitel hinzuzufügen',
  'Kapitola: ':
      'Kapitel: ',
  'Žádná kapitola':
      'Kein Kapitel',
  'bez kapitol':
      'keine Kapitel',
  'kapitola {0} z {1}':
      'Kapitel {0} von {1}',
  'Nová audiokniha':
      'Neues Hörbuch',
  'Nová složka':
      'Neuer Ordner',
  'Název knihy':
      'Buchtitel',
  'Třeba Itálie nebo Noc':
      'Zum Beispiel Italien oder Nacht',
  'Složku nelze vytvořit: {0}':
      'Ordner konnte nicht erstellt werden: {0}',
  'AUDIOKNIHY':
      'HÖRBÜCHER',
  'RÁDIA':
      'RADIO',
  'Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.':
      'Hier ist noch nichts. Lege dein erstes Buch an und füge Kapitel hinzu.',
  'Zatím tu nic není. Založ první složku a nahraj do ní rádia.':
      'Hier ist noch nichts. Lege deinen ersten Ordner an und füge Sender hinzu.',
  'Přidána 1 kapitola':
      '1 Kapitel hinzugefügt',
  'Přidáno kapitol: {0}':
      'Kapitel hinzugefügt: {0}',
  'Přidáno 1 rádio':
      '1 Sender hinzugefügt',
  'Přidáno rádií: {0}':
      'Sender hinzugefügt: {0}',
  'Import selhal: {0}':
      'Import fehlgeschlagen: {0}',
  'Přejmenovat složku':
      'Ordner umbenennen',
  'Nelze přejmenovat: {0}':
      'Umbenennen nicht möglich: {0}',
  'Smazat knihu „{0}“?':
      'Buch „{0}“ löschen?',
  'Smazat složku „{0}“?':
      'Ordner „{0}“ löschen?',
  'Smažou se všechny kapitoly ({0}). Tohle nejde vrátit.':
      'Alle Kapitel werden gelöscht ({0}). Das kann nicht rückgängig gemacht werden.',
  'Smažou se i všechna rádia v ní ({0}). Tohle nejde vrátit.':
      'Alle Sender darin werden ebenfalls gelöscht ({0}). Das kann nicht rückgängig gemacht werden.',
  'Smazat kapitolu „{0}“?':
      'Kapitel „{0}“ löschen?',
  'Smazat rádio „{0}“?':
      'Sender „{0}“ löschen?',
  'Soubor se smaže z telefonu. Tohle nejde vrátit.':
      'Die Datei wird vom Telefon gelöscht. Das kann nicht rückgängig gemacht werden.',
  'Soubor se smaže z počítače. Tohle nejde vrátit.':
      'Die Datei wird vom Computer gelöscht. Das kann nicht rückgängig gemacht werden.',
  'Přejmenovat':
      'Umbenennen',
  'Smazat složku':
      'Ordner löschen',
  'Kniha je prázdná. Přidej kapitoly (MP3, M4B, M4A). Seřadí se podle názvu a čísel.':
      'Das Buch ist leer. Füge Kapitel hinzu (MP3, M4B, M4A). Sie werden nach Name und Nummer sortiert.',
  'Složka je prázdná. Přidej MP3 nebo FLAC soubory, každý soubor bude jedno rádio.':
      'Der Ordner ist leer. Füge MP3- oder FLAC-Dateien hinzu, jede Datei wird ein Sender.',
  'Přidat kapitoly':
      'Kapitel hinzufügen',
  'Přidat rádia (MP3, FLAC)':
      'Sender hinzufügen (MP3, FLAC)',
  'Tip: audioknihy jsou v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      'Tipp: Hörbücher findest du in der App Dateien unter Auf meinem iPhone > NIGHTWAVE > {0}.',
  'Tip: rádia jsou vidět i v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      'Tipp: Sender findest du auch in der App Dateien unter Auf meinem iPhone > NIGHTWAVE > {0}.',
  'Tip: všechno je ve složce {0}.':
      'Tipp: Alles liegt im Ordner {0}.',
  'Každá podsložka v {0} je jedna kniha, kapitoly se řadí podle názvu a čísel (2 je před 10). Aplikace si u každé knihy pamatuje kapitolu a místo, kde jsi skončil.':
      'Jeder Unterordner in {0} ist ein Buch, Kapitel werden nach Name und Nummer sortiert (2 vor 10). Die App merkt sich in jedem Buch Kapitel und Stelle.',
  'Složky a soubory můžeš do {0} kopírovat ve velkém. Název a obrázek rádia se berou z tagů souboru.':
      'Du kannst ganze Ordner und viele Dateien auf einmal in {0} kopieren. Name und Bild des Senders kommen aus den Tags der Datei.',
  'Otevřít složku Nightwave':
      'Nightwave-Ordner öffnen',
  'ÚSPORA MÍSTA':
      'SPEICHER SPAREN',
  'Živá aktivita':
      'Live-Aktivität',
  'Průběh převodu i na zamčené obrazovce a v Dynamic Islandu.':
      'Fortschritt auch auf dem Sperrbildschirm und in der Dynamic Island.',
  'Převod běží v telefonu, hodina zvuku trvá zhruba minutu. Nech aplikaci otevřenou (nebo ať hraje rádio). Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      'Die Umwandlung läuft auf dem Telefon, eine Stunde Ton dauert etwa eine Minute. Lass die App offen (oder das Radio laufen). Namen, Bilder, Frequenzen, Speicherplätze und Kapitelstände bleiben erhalten.',
  'Převod běží v počítači. Nech aplikaci otevřenou. Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      'Die Umwandlung läuft auf dem Computer. Lass die App offen. Namen, Bilder, Frequenzen, Speicherplätze und Kapitelstände bleiben erhalten.',
  'Zmenšit audioknihy?':
      'Hörbücher verkleinern?',
  'Zmenšit rádia?':
      'Sender verkleinern?',
  'Všechny audioknihy se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      'Alle Hörbücher werden in {0} umgewandelt. Die Originale werden nach erfolgreicher Umwandlung gelöscht, das kann nicht rückgängig gemacht werden. Bereits kleine Dateien werden übersprungen.',
  'Všechna rádia se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      'Alle Sender werden in {0} umgewandelt. Die Originale werden nach erfolgreicher Umwandlung gelöscht, das kann nicht rückgängig gemacht werden. Bereits kleine Dateien werden übersprungen.',
  'Zrušit':
      'Abbrechen',
  'Zmenšit':
      'Verkleinern',
  'Počkej, převádí se rádia':
      'Warte, Sender werden umgewandelt',
  'Počkej, převádí se audioknihy':
      'Warte, Hörbücher werden umgewandelt',
  'Žádné audioknihy':
      'Keine Hörbücher',
  'Žádná rádia':
      'Keine Sender',
  'Zmenšit audioknihy':
      'Hörbücher verkleinern',
  'Zmenšit rádia':
      'Sender verkleinern',
  'Naposledy ušetřeno {0} ({1} souborů).':
      'Zuletzt {0} gespart ({1} Dateien).',
  'Převádím {0} z {1}: {2} ({3})':
      'Umwandlung {0} von {1}: {2} ({3})',
  'Zatím ušetřeno {0}. Velké soubory trvají déle, malé a už úsporné se přeskočí hned.':
      'Bisher {0} gespart. Große Dateien dauern länger, kleine werden sofort übersprungen.',
  'Zastavit po tomto souboru':
      'Nach dieser Datei anhalten',
  'DYNAMIKA':
      'DYNAMIK',
  'Klidná':
      'Ruhig',
  'Divoká':
      'Wild',
  'Plynulý, klidný pohyb.':
      'Sanfte, ruhige Bewegung.',
  'Normální reakce na hudbu.':
      'Normale Reaktion auf die Musik.',
  'Využije celý rozsah, rychle poskakuje do rytmu.':
      'Nutzt den vollen Bereich und springt im Takt.',
  'BARVY':
      'FARBEN',
  'ROZBOR ZVUKU':
      'TONANALYSE',
  'Zatím žádná rádia.':
      'Noch keine Sender.',
  'Hotovo: všech {0} skladeb je rozebraných.':
      'Fertig: Alle {0} Titel sind analysiert.',
  'Rozebírám na pozadí: {0} z {1} hotovo…':
      'Analyse im Hintergrund: {0} von {1} fertig…',
  'Rozebráno {0} z {1}. Zbytek se nepovedl.':
      '{0} von {1} analysiert. Der Rest ist fehlgeschlagen.',
  'Každé rádio se rozebere jen jednou, výsledek zůstane ve složce {0}. Když rádio smažeš nebo nahradíš, jeho rozbor se smaže sám.':
      'Jeder Sender wird nur einmal analysiert, das Ergebnis bleibt im Ordner {0}. Wenn du einen Sender löschst oder ersetzt, wird auch seine Analyse gelöscht.',
  'Rozebrat chybějící':
      'Fehlende analysieren',
  'Podle telefonu':
      'Wie das Telefon',
  'Podle systému':
      'Wie das System',
  'Natrvalo':
      'Fest',
  'Uložit':
      'Speichern',
  'Smazat':
      'Löschen',
  'VZHLED A IKONA':
      'AUSSEHEN UND SYMBOL',
  'Téma':
      'Design',
  'TÉMA':
      'DESIGN',
  'Ikona aplikace':
      'App-Symbol',
  'IKONA APLIKACE':
      'APP-SYMBOL',
  'Video vizualizace':
      'Videovisualisierung',
  'Náhodně':
      'Zufällig',
  'VIDEO VIZUALIZACE':
      'VIDEOVISUALISIERUNG',
  'Oznámení':
      'Hinweise',
  '{0} z {1}':
      '{0} von {1}',
  'OZNÁMENÍ':
      'HINWEISE',
  'Zapnutá':
      'An',
  'Vypnutá':
      'Aus',
  'ŽIVÁ AKTIVITA':
      'LIVE-AKTIVITÄT',
  'Vizualizér':
      'Visualizer',
  'VIZUALIZÉR':
      'VISUALIZER',
  'Jazyk':
      'Sprache',
  'JAZYK':
      'SPRACHE',
  'Vzhled v tmavém režimu.':
      'Aussehen im Dunkelmodus.',
  'Vzhled ve světlém režimu.':
      'Aussehen im hellen Modus.',
  'světlý':
      'hell',
  'tmavý':
      'dunkel',
  'Světlý režim':
      'Heller Modus',
  'Tmavý režim':
      'Dunkelmodus',
  'Ikonu se nepodařilo změnit':
      'Das Symbol konnte nicht geändert werden',
  'NEON':
      'NEON',
  'KONTEJNER':
      'CONTAINER',
  'Po změně ikony iPhone ukáže krátké upozornění, to je normální.':
      'Nach dem Wechsel zeigt das iPhone kurz einen Hinweis, das ist normal.',
  'Ikona na ploše se může změnit až za pár vteřin.':
      'Das Symbol auf dem Startbildschirm ändert sich eventuell erst nach einigen Sekunden.',
  'Ikona se mění v Docku, dokud aplikace běží.':
      'Das Symbol ändert sich im Dock, solange die App läuft.',
  'Ikona se mění na hlavním panelu, dokud aplikace běží.':
      'Das Symbol ändert sich in der Taskleiste, solange die App läuft.',
  'Často':
      'Oft',
  'Normálně':
      'Normal',
  'Zřídka':
      'Selten',
  'Všechny':
      'Alle',
  'Občas':
      'Manchmal',
  'Ne':
      'Nein',
  'Windows':
      'Windows',
  'Geiss':
      'Geiss',
  'Efekt na displeji místo obrázku alba: ze starého Windows Media Playeru a z Winampu (Geiss). Zapíná se přepínačem vlevo nahoře na obrázku, klepnutím na efekt přepneš na další.':
      'Ein Effekt auf dem Display statt des Albumbilds: aus dem alten Windows Media Player und aus Winamp (Geiss). Eingeschaltet wird er links oben im Bild, ein Tipp auf den Effekt wechselt zum nächsten.',
  'Náhodně střídat a míchat':
      'Zufällig wechseln und mischen',
  'Jako originál: efekty se samy mění do rytmu a občas se dva smíchají dohromady.':
      'Wie im Original: Effekte wechseln im Takt und manchmal mischen sich zwei.',
  'Jak často':
      'Wie oft',
  'Které efekty':
      'Welche Effekte',
  'Skládání efektů na sebe':
      'Effekte stapeln',
  'Na hlavní efekt se pokládají další (Windows na Windows, Geiss na Geisse) a samy se střídají. Občas: nanejvýš jeden navíc. Často: jeden až dva.':
      'Über den Haupteffekt legen sich weitere (Windows auf Windows, Geiss auf Geiss) und wechseln von selbst. Manchmal: höchstens einer zusätzlich. Oft: einer oder zwei.',
  'Ukazovat název efektu':
      'Namen des Effekts zeigen',
  'EFEKTY (ZAČÍNÁ SE VYBRANÝM)':
      'EFFEKTE (BEGINNT MIT DEM GEWÄHLTEN)',
  'EFEKT':
      'EFFEKT',
  'Nightwave na zamčené obrazovce a v Dynamic Islandu. Na iPhonu musí být živé aktivity povolené (Nastavení, Nightwave, Živé aktivity).':
      'Nightwave auf dem Sperrbildschirm und in der Dynamic Island. Live-Aktivitäten müssen auf dem iPhone erlaubt sein (Einstellungen, Nightwave, Live-Aktivitäten).',
  'Přehrávání a vizualizér':
      'Wiedergabe und Visualizer',
  'Co hraje a pod tím svítící sloupce vizualizéru do rytmu (iOS je obnovuje asi jednou za sekundu). U audioknihy postup kapitoly. Ovládání je v přehrávači na zamčené obrazovce.':
      'Was gerade läuft, darunter leuchtende Balken im Takt (iOS aktualisiert sie etwa einmal pro Sekunde). Bei Hörbüchern der Kapitelfortschritt. Gesteuert wird im Player auf dem Sperrbildschirm.',
  'Zmenšování souborů':
      'Dateien verkleinern',
  'Průběh převodu v Úspoře místa.':
      'Fortschritt der Umwandlung unter Speicher sparen.',
  'Která krátká oznámení se mají ukazovat. Chybová hlášení se ukážou vždy.':
      'Welche kurzen Hinweise erscheinen sollen. Fehlermeldungen werden immer gezeigt.',
  'Složka Nightwave v telefonu':
      'Nightwave-Ordner auf dem Telefon',
  'Aby se rádia a audioknihy daly kopírovat ve velkém, může mít Nightwave vlastní složku přímo v úložišti telefonu. Android k tomu chce povolit přístup ke všem souborům. Bez toho aplikace funguje taky, jen se soubory přidávají po jednom.':
      'Damit du viele Sender und Hörbücher auf einmal kopieren kannst, kann Nightwave einen eigenen Ordner direkt im Telefonspeicher haben. Dafür verlangt Android den Zugriff auf alle Dateien. Die App funktioniert auch ohne, dann fügst du Dateien einzeln hinzu.',
  'Teď ne':
      'Nicht jetzt',
  'Povolit':
      'Erlauben',
  'Povolit složku Nightwave v telefonu':
      'Nightwave-Ordner auf dem Telefon erlauben',
  'Hraje':
      'Läuft',
  'SLOŽKY S RÁDII':
      'SENDERORDNER',
  'Vybráno':
      'Ausgewählt',
  'Spravovat složky a rádia':
      'Ordner und Sender verwalten',
  'STANICE · {0}':
      'SENDER · {0}',
  'Živě':
      'Live',
  'Naladěno':
      'Eingestellt',
  'Spravovat audioknihy':
      'Hörbücher verwalten',
  'KAPITOLY · {0}':
      'KAPITEL · {0}',
  'Dohráno · {0}':
      'Beendet · {0}',
  'Rozposloucháno · méně než minuta':
      'Angefangen · weniger als eine Minute',
  'Rozposloucháno · {0} min':
      'Angefangen · {0} min',
  'Posloucháš':
      'Läuft gerade',
  'Pozastaveno':
      'Pausiert',
  'Tmavý':
      'Dunkel',
  'Světlý':
      'Hell',
  'Západ slunce':
      'Sonnenuntergang',
  'Chrom':
      'Chrom',
  'Liquid Glass':
      'Liquid Glass',
  'Miami 84':
      'Miami 84',
  'Vaporwave':
      'Vaporwave',
  'Jantarový terminál':
      'Bernstein-Terminal',
  'Kapesní konzole':
      'Taschenkonsole',
  'Kancelář 95':
      'Büro 95',
  'Kazeťák':
      'Ghettoblaster',
  'prázdná':
      'leer',
  'Ladím…':
      'Suche…',
  'Chvilku strpení':
      'Einen Moment',
  'Ticho v éteru':
      'Funkstille',
  'LADÍM':
      'SUCHE',
  'ŽIVĚ':
      'LIVE',
  'VYPNUTO':
      'AUS',
  'zbývá {0}':
      'noch {0}',
  'Klepni a přidej první rádia':
      'Tippen, um die ersten Sender hinzuzufügen',
  'LADÍM STANICI…':
      'SENDERSUCHE…',
  'NORMÁL':
      'NORMAL',
  'Sloupce':
      'Balken',
  'Mono':
      'Mono',
  'Stereo':
      'Stereo',
  'Ručičky':
      'Zeiger',
  'Matice':
      'Matrix',
  'Zrcadlo':
      'Spiegel',
  'Elektrika':
      'Elektrik',
  'Osciloskop':
      'Oszilloskop',
  'Historie':
      'Verlauf',
  'Vodopád':
      'Wasserfall',
  'Vlna':
      'Welle',
  'Kazeta':
      'Kassette',
  'Částice':
      'Partikel',
  'Plameny':
      'Flammen',
  'Klasická':
      'Klassisch',
  'Podle tématu':
      'Wie das Design',
  'Neon':
      'Neon',
  'Oheň':
      'Feuer',
  'Led':
      'Eis',
  'Fosfor':
      'Phosphor',
  'Jantar':
      'Bernstein',
  'Synthwave':
      'Synthwave',
  'Duha':
      'Regenbogen',
  'Bílá':
      'Weiß',
  'Vír':
      'Wirbel',
  'Kaleidoskop':
      'Kaleidoskop',
  'Tunel':
      'Tunnel',
  'Plazma':
      'Plasma',
  'Hvězdy':
      'Sterne',
  'Geiss kruh':
      'Geiss Ring',
  'Geiss vlny':
      'Geiss Wellen',
  'Geiss paprsky':
      'Geiss Strahlen',
  'Spirála':
      'Spirale',
  'Ohňostroj':
      'Feuerwerk',
  'Vlnky':
      'Wellenringe',
  'Spektrum':
      'Spektrum',
  'Květ':
      'Blüte',
  'Laser':
      'Laser',
  'Čekám na rozbor zvuku…':
      'Warte auf die Tonanalyse…',
  'Vybrat audioknihu':
      'Hörbuch wählen',
  'Vybrat složku s rádii':
      'Senderordner wählen',
  'RYCHLOST ČTENÍ':
      'LESETEMPO',
  'pomalu':
      'langsam',
  'Rádia':
      'Radio',
  'Knihy':
      'Bücher',
  'SLOŽKY':
      'ORDNER',
  'Nastavení':
      'Einstellungen',
  'NASTAVENÍ':
      'EINSTELLUNGEN',
  'Přidat soubory…':
      'Dateien hinzufügen…',
  'Otevřít složku':
      'Ordner öffnen',
  'Ukázat ve složce':
      'Im Ordner zeigen',
  'Přehrát':
      'Abspielen',
  'Přetáhni sem soubory nebo celou složku s hudbou.':
      'Zieh Dateien oder einen ganzen Musikordner hierher.',
  'Pusť a přidám do audioknih':
      'Loslassen, um sie zu den Hörbüchern hinzuzufügen',
  'Pusť a přidám do rádií':
      'Loslassen, um sie zum Radio hinzuzufügen',
  'rychle':
      'schnell',
  'Normální rychlost':
      'Normales Tempo',
  'Šum při ladění':
      'Rauschen beim Suchen',
  'ŠUM PŘI LADĚNÍ':
      'RAUSCHEN BEIM SUCHEN',
  'Šum při přepínání stanic':
      'Rauschen beim Senderwechsel',
  'Hlasitost šumu':
      'Lautstärke des Rauschens',
  'Krátké zašumění jako u starého rádia. Když ho vypneš, stanice se přepnou rychle a potichu.':
      'Kurzes Rauschen wie bei einem alten Radio. Ausgeschaltet wechseln die Sender schnell und leise.',
  'Vypnutý':
      'Aus',
  'HOTOVO':
      'FERTIG',
  'ušetřeno {0}':
      '{0} gespart',
  'Audioknihy zmenšeny':
      'Hörbücher verkleinert',
  'Rádia zmenšena':
      'Sender verkleinert',
  'Zmenšuji audioknihy':
      'Hörbücher werden kleiner',
  'Zmenšuji rádia':
      'Sender werden kleiner',
  'NIGHTWAVE · ÚSPORA MÍSTA':
      'NIGHTWAVE · SPEICHER SPAREN',
  'NIGHTWAVE · AUDIOKNIHA':
      'NIGHTWAVE · HÖRBUCH',
  'POZASTAVENO':
      'PAUSIERT',
};

/// Polsky podle ceskych textu.
const plTexts = <String, String>{
  'Název video vizualizace':
      'Nazwa wizualizacji wideo',
  'Název vizualizéru při přepnutí':
      'Nazwa wizualizera przy zmianie',
  'Vysvětlení NORMÁL / NONSTOP':
      'Wyjaśnienie NORMALNY / NONSTOP',
  'Předvolby (uložení, smazání, nápověda)':
      'Pamięci stacji (zapis, usunięcie, podpowiedzi)',
  'Přidání souborů do knihovny':
      'Pliki dodane do biblioteki',
  '{0} · nezačato':
      '{0} · nierozpoczęte',
  '{0} · dočteno':
      '{0} · ukończone',
  'Kapitola {0} z {1}':
      'Rozdział {0} z {1}',
  'KAPITOLA {0}/{1}':
      'ROZDZIAŁ {0}/{1}',
  'LADÍM…':
      'STROJENIE…',
  'Zadej název':
      'Wpisz nazwę',
  'Název obsahuje nepovolený znak':
      'Nazwa zawiera niedozwolony znak',
  'Tento název je rezervovaný':
      'Ta nazwa jest zarezerwowana',
  'Složka už existuje':
      'Folder już istnieje',
  '1 stanice':
      '1 stacja',
  '{0} stanice':
      '{0} stacje',
  '{0} stanic':
      '{0} stacji',
  '1 kapitola':
      '1 rozdział',
  '{0} kapitoly':
      '{0} rozdziały',
  '{0} kapitol':
      '{0} rozdziałów',
  'HE-AAC 64 kb/s, na mluvené slovo ideální':
      'HE-AAC 64 kb/s, idealne do mowy',
  'Vysoká':
      'Wysoka',
  'AAC 192 kb/s, prakticky stejná':
      'AAC 192 kb/s, praktycznie taka sama',
  'Dobrá':
      'Dobra',
  'AAC 160 kb/s, rozdíl těžko poznáš':
      'AAC 160 kb/s, trudno odróżnić',
  'Úsporná':
      'Oszczędna',
  'AAC 128 kb/s, dobrá':
      'AAC 128 kb/s, dobra',
  'Malá':
      'Mała',
  'AAC 96 kb/s, na mluvené slovo stačí':
      'AAC 96 kb/s, wystarczy do mowy',
  'Stejná':
      'Taka sama',
  'AAC 256 kb/s, k nerozeznání':
      'AAC 256 kb/s, nie do odróżnienia',
  'HE-AAC 64 kb/s, na rádio stačí':
      'HE-AAC 64 kb/s, wystarczy do radia',
  'Zastaveno':
      'Zatrzymano',
  'Hotovo':
      'Gotowe',
  'Rádio':
      'Radio',
  'Nightwave':
      'Nightwave',
  'Nightwave Žár':
      'Nightwave Żar',
  'Nightwave Smaragd':
      'Nightwave Szmaragd',
  'Nightwave Ledovec':
      'Nightwave Lodowiec',
  'Nightwave Soumrak':
      'Nightwave Zmierzch',
  'Nightwave Miami':
      'Nightwave Miami',
  'Nightwave Jantar':
      'Nightwave Bursztyn',
  'Nightwave Chrom':
      'Nightwave Chrom',
  'Kontejner rezavý':
      'Zardzewiały kontener',
  'Kontejner modrý':
      'Niebieski kontener',
  'Kontejner oranžový':
      'Pomarańczowy kontener',
  'Kontejner zelený':
      'Zielony kontener',
  'PŘEJEĎ DO STRANY: DALŠÍ EFEKT · DOLŮ: ZPĚT':
      'PRZESUŃ W BOK: NASTĘPNY EFEKT · W DÓŁ: WSTECZ',
  'PŘETÁHNI DO STRANY: DALŠÍ EFEKT · ESC: ZPĚT':
      'PRZECIĄGNIJ W BOK: NASTĘPNY EFEKT · ESC: WSTECZ',
  'Zahřívám elektronky…':
      'Lampy się nagrzewają…',
  'Přidat knihy':
      'Dodaj książki',
  'Přidat rádia':
      'Dodaj stacje',
  'Nonstop: rádio hraje dál, i když pustíš hudbu v jiné aplikaci':
      'Nonstop: radio gra dalej, nawet gdy włączysz muzykę w innej aplikacji',
  'Normál: jiná hudební aplikace rádio zastaví':
      'Normalny: inna aplikacja muzyczna zatrzyma radio',
  'Kanál: ':
      'Kanał: ',
  'Žádná stanice':
      'Brak stacji',
  'FM {0} · ladím…':
      'FM {0} · strojenie…',
  'Vizualizér: {0}':
      'Wizualizer: {0}',
  'Podrž tlačítko a uloží se sem právě naladěná stanice':
      'Przytrzymaj przycisk, aby zapisać tu bieżącą stację',
  'Nejdřív nalaď stanici':
      'Najpierw dostrój stację',
  'Uloženo na předvolbu {0}':
      'Zapisano w pamięci {0}',
  'Předvolba {0} vymazána':
      'Pamięć {0} wyczyszczona',
  'KAPITOLA':
      'ROZDZIAŁ',
  'ŽÁDNÁ KNIHA':
      'BRAK KSIĄŻKI',
  'PRÁZDNÁ KNIHA':
      'PUSTA KSIĄŻKA',
  'Klepni a přidej audioknihu':
      'Dotknij, aby dodać audiobook',
  'Klepni a přidej kapitoly':
      'Dotknij, aby dodać rozdziały',
  'Kapitola: ':
      'Rozdział: ',
  'Žádná kapitola':
      'Brak rozdziału',
  'bez kapitol':
      'brak rozdziałów',
  'kapitola {0} z {1}':
      'rozdział {0} z {1}',
  'Nová audiokniha':
      'Nowy audiobook',
  'Nová složka':
      'Nowy folder',
  'Název knihy':
      'Tytuł książki',
  'Třeba Itálie nebo Noc':
      'Na przykład Włochy albo Noc',
  'Složku nelze vytvořit: {0}':
      'Nie udało się utworzyć folderu: {0}',
  'AUDIOKNIHY':
      'AUDIOBOOKI',
  'RÁDIA':
      'RADIO',
  'Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.':
      'Nic tu jeszcze nie ma. Utwórz pierwszą książkę i dodaj do niej rozdziały.',
  'Zatím tu nic není. Založ první složku a nahraj do ní rádia.':
      'Nic tu jeszcze nie ma. Utwórz pierwszy folder i dodaj do niego stacje.',
  'Přidána 1 kapitola':
      'Dodano 1 rozdział',
  'Přidáno kapitol: {0}':
      'Dodane rozdziały: {0}',
  'Přidáno 1 rádio':
      'Dodano 1 stację',
  'Přidáno rádií: {0}':
      'Dodane stacje: {0}',
  'Import selhal: {0}':
      'Import nie powiódł się: {0}',
  'Přejmenovat složku':
      'Zmień nazwę folderu',
  'Nelze přejmenovat: {0}':
      'Nie udało się zmienić nazwy: {0}',
  'Smazat knihu „{0}“?':
      'Usunąć książkę „{0}”?',
  'Smazat složku „{0}“?':
      'Usunąć folder „{0}”?',
  'Smažou se všechny kapitoly ({0}). Tohle nejde vrátit.':
      'Wszystkie rozdziały zostaną usunięte ({0}). Tego nie można cofnąć.',
  'Smažou se i všechna rádia v ní ({0}). Tohle nejde vrátit.':
      'Wszystkie stacje w środku też zostaną usunięte ({0}). Tego nie można cofnąć.',
  'Smazat kapitolu „{0}“?':
      'Usunąć rozdział „{0}”?',
  'Smazat rádio „{0}“?':
      'Usunąć stację „{0}”?',
  'Soubor se smaže z telefonu. Tohle nejde vrátit.':
      'Plik zostanie usunięty z telefonu. Tego nie można cofnąć.',
  'Soubor se smaže z počítače. Tohle nejde vrátit.':
      'Plik zostanie usunięty z komputera. Tego nie można cofnąć.',
  'Přejmenovat':
      'Zmień nazwę',
  'Smazat složku':
      'Usuń folder',
  'Kniha je prázdná. Přidej kapitoly (MP3, M4B, M4A). Seřadí se podle názvu a čísel.':
      'Książka jest pusta. Dodaj rozdziały (MP3, M4B, M4A). Są sortowane według nazwy i numeru.',
  'Složka je prázdná. Přidej MP3 nebo FLAC soubory, každý soubor bude jedno rádio.':
      'Folder jest pusty. Dodaj pliki MP3 lub FLAC, każdy plik będzie jedną stacją.',
  'Přidat kapitoly':
      'Dodaj rozdziały',
  'Přidat rádia (MP3, FLAC)':
      'Dodaj stacje (MP3, FLAC)',
  'Tip: audioknihy jsou v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      'Wskazówka: audiobooki są w aplikacji Pliki, w Na moim iPhonie > NIGHTWAVE > {0}.',
  'Tip: rádia jsou vidět i v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      'Wskazówka: stacje są też w aplikacji Pliki, w Na moim iPhonie > NIGHTWAVE > {0}.',
  'Tip: všechno je ve složce {0}.':
      'Wskazówka: wszystko jest w folderze {0}.',
  'Každá podsložka v {0} je jedna kniha, kapitoly se řadí podle názvu a čísel (2 je před 10). Aplikace si u každé knihy pamatuje kapitolu a místo, kde jsi skončil.':
      'Każdy podfolder w {0} to jedna książka, rozdziały są sortowane według nazwy i numeru (2 przed 10). Aplikacja pamięta rozdział i miejsce w każdej książce.',
  'Složky a soubory můžeš do {0} kopírovat ve velkém. Název a obrázek rádia se berou z tagů souboru.':
      'Do {0} możesz kopiować całe foldery i wiele plików naraz. Nazwa i obraz stacji pochodzą z tagów pliku.',
  'Otevřít složku Nightwave':
      'Otwórz folder Nightwave',
  'ÚSPORA MÍSTA':
      'OSZCZĘDZANIE MIEJSCA',
  'Živá aktivita':
      'Aktywność na żywo',
  'Průběh převodu i na zamčené obrazovce a v Dynamic Islandu.':
      'Postęp także na zablokowanym ekranie i w Dynamic Island.',
  'Převod běží v telefonu, hodina zvuku trvá zhruba minutu. Nech aplikaci otevřenou (nebo ať hraje rádio). Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      'Konwersja działa w telefonie, godzina dźwięku trwa około minuty. Zostaw aplikację otwartą (albo włączone radio). Nazwy, obrazy, częstotliwości, pamięci i postęp rozdziałów zostaną zachowane.',
  'Převod běží v počítači. Nech aplikaci otevřenou. Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      'Konwersja działa na komputerze. Zostaw aplikację otwartą. Nazwy, obrazy, częstotliwości, pamięci i postęp rozdziałów zostaną zachowane.',
  'Zmenšit audioknihy?':
      'Zmniejszyć audiobooki?',
  'Zmenšit rádia?':
      'Zmniejszyć stacje?',
  'Všechny audioknihy se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      'Wszystkie audiobooki zostaną przekonwertowane do {0}. Oryginały zostaną usunięte po udanej konwersji, tego nie można cofnąć. Pliki, które już są małe, zostaną pominięte.',
  'Všechna rádia se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      'Wszystkie stacje zostaną przekonwertowane do {0}. Oryginały zostaną usunięte po udanej konwersji, tego nie można cofnąć. Pliki, które już są małe, zostaną pominięte.',
  'Zrušit':
      'Anuluj',
  'Zmenšit':
      'Zmniejsz',
  'Počkej, převádí se rádia':
      'Poczekaj, trwa konwersja stacji',
  'Počkej, převádí se audioknihy':
      'Poczekaj, trwa konwersja audiobooków',
  'Žádné audioknihy':
      'Brak audiobooków',
  'Žádná rádia':
      'Brak stacji',
  'Zmenšit audioknihy':
      'Zmniejsz audiobooki',
  'Zmenšit rádia':
      'Zmniejsz stacje',
  'Naposledy ušetřeno {0} ({1} souborů).':
      'Ostatnio zaoszczędzono {0} ({1} plików).',
  'Převádím {0} z {1}: {2} ({3})':
      'Konwersja {0} z {1}: {2} ({3})',
  'Zatím ušetřeno {0}. Velké soubory trvají déle, malé a už úsporné se přeskočí hned.':
      'Na razie zaoszczędzono {0}. Duże pliki trwają dłużej, małe są pomijane od razu.',
  'Zastavit po tomto souboru':
      'Zatrzymaj po tym pliku',
  'DYNAMIKA':
      'DYNAMIKA',
  'Klidná':
      'Spokojna',
  'Divoká':
      'Dzika',
  'Plynulý, klidný pohyb.':
      'Płynny, spokojny ruch.',
  'Normální reakce na hudbu.':
      'Normalna reakcja na muzykę.',
  'Využije celý rozsah, rychle poskakuje do rytmu.':
      'Wykorzystuje cały zakres i skacze w rytm.',
  'BARVY':
      'KOLORY',
  'ROZBOR ZVUKU':
      'ANALIZA DŹWIĘKU',
  'Zatím žádná rádia.':
      'Nie ma jeszcze stacji.',
  'Hotovo: všech {0} skladeb je rozebraných.':
      'Gotowe: wszystkie utwory ({0}) są przeanalizowane.',
  'Rozebírám na pozadí: {0} z {1} hotovo…':
      'Analiza w tle: {0} z {1}…',
  'Rozebráno {0} z {1}. Zbytek se nepovedl.':
      'Przeanalizowano {0} z {1}. Reszta się nie udała.',
  'Každé rádio se rozebere jen jednou, výsledek zůstane ve složce {0}. Když rádio smažeš nebo nahradíš, jeho rozbor se smaže sám.':
      'Każda stacja jest analizowana tylko raz, wynik zostaje w folderze {0}. Gdy usuniesz lub zastąpisz stację, jej analiza też zniknie.',
  'Rozebrat chybějící':
      'Przeanalizuj brakujące',
  'Podle telefonu':
      'Jak telefon',
  'Podle systému':
      'Jak system',
  'Natrvalo':
      'Na stałe',
  'Uložit':
      'Zapisz',
  'Smazat':
      'Usuń',
  'VZHLED A IKONA':
      'WYGLĄD I IKONA',
  'Téma':
      'Motyw',
  'TÉMA':
      'MOTYW',
  'Ikona aplikace':
      'Ikona aplikacji',
  'IKONA APLIKACE':
      'IKONA APLIKACJI',
  'Video vizualizace':
      'Wizualizacja wideo',
  'Náhodně':
      'Losowo',
  'VIDEO VIZUALIZACE':
      'WIZUALIZACJA WIDEO',
  'Oznámení':
      'Powiadomienia',
  '{0} z {1}':
      '{0} z {1}',
  'OZNÁMENÍ':
      'POWIADOMIENIA',
  'Zapnutá':
      'Włączona',
  'Vypnutá':
      'Wyłączona',
  'ŽIVÁ AKTIVITA':
      'AKTYWNOŚĆ NA ŻYWO',
  'Vizualizér':
      'Wizualizer',
  'VIZUALIZÉR':
      'WIZUALIZER',
  'Jazyk':
      'Język',
  'JAZYK':
      'JĘZYK',
  'Vzhled v tmavém režimu.':
      'Wygląd w trybie ciemnym.',
  'Vzhled ve světlém režimu.':
      'Wygląd w trybie jasnym.',
  'světlý':
      'jasny',
  'tmavý':
      'ciemny',
  'Světlý režim':
      'Tryb jasny',
  'Tmavý režim':
      'Tryb ciemny',
  'Ikonu se nepodařilo změnit':
      'Nie udało się zmienić ikony',
  'NEON':
      'NEON',
  'KONTEJNER':
      'KONTENER',
  'Po změně ikony iPhone ukáže krátké upozornění, to je normální.':
      'Po zmianie iPhone pokaże krótki komunikat, to normalne.',
  'Ikona na ploše se může změnit až za pár vteřin.':
      'Ikona na ekranie głównym może zmienić się dopiero po kilku sekundach.',
  'Ikona se mění v Docku, dokud aplikace běží.':
      'Ikona zmienia się w Docku, dopóki aplikacja działa.',
  'Ikona se mění na hlavním panelu, dokud aplikace běží.':
      'Ikona zmienia się na pasku zadań, dopóki aplikacja działa.',
  'Často':
      'Często',
  'Normálně':
      'Normalnie',
  'Zřídka':
      'Rzadko',
  'Všechny':
      'Wszystkie',
  'Občas':
      'Czasami',
  'Ne':
      'Nie',
  'Windows':
      'Windows',
  'Geiss':
      'Geiss',
  'Efekt na displeji místo obrázku alba: ze starého Windows Media Playeru a z Winampu (Geiss). Zapíná se přepínačem vlevo nahoře na obrázku, klepnutím na efekt přepneš na další.':
      'Efekt na wyświetlaczu zamiast okładki: ze starego Windows Media Playera i z Winampa (Geiss). Włącza się go przełącznikiem w lewym górnym rogu obrazu, dotknij efektu, aby przejść do następnego.',
  'Náhodně střídat a míchat':
      'Losowo zmieniaj i mieszaj',
  'Jako originál: efekty se samy mění do rytmu a občas se dva smíchají dohromady.':
      'Jak w oryginale: efekty zmieniają się w rytm, a czasem dwa się mieszają.',
  'Jak často':
      'Jak często',
  'Které efekty':
      'Które efekty',
  'Skládání efektů na sebe':
      'Nakładanie efektów',
  'Na hlavní efekt se pokládají další (Windows na Windows, Geiss na Geisse) a samy se střídají. Občas: nanejvýš jeden navíc. Často: jeden až dva.':
      'Na główny efekt nakładają się kolejne (Windows na Windows, Geiss na Geiss) i same się zmieniają. Czasami: najwyżej jeden dodatkowy. Często: jeden lub dwa.',
  'Ukazovat název efektu':
      'Pokazuj nazwę efektu',
  'EFEKTY (ZAČÍNÁ SE VYBRANÝM)':
      'EFEKTY (ZACZYNA OD WYBRANEGO)',
  'EFEKT':
      'EFEKT',
  'Nightwave na zamčené obrazovce a v Dynamic Islandu. Na iPhonu musí být živé aktivity povolené (Nastavení, Nightwave, Živé aktivity).':
      'Nightwave na zablokowanym ekranie i w Dynamic Island. Aktywności na żywo muszą być włączone w iPhonie (Ustawienia, Nightwave, Aktywności na żywo).',
  'Přehrávání a vizualizér':
      'Odtwarzanie i wizualizer',
  'Co hraje a pod tím svítící sloupce vizualizéru do rytmu (iOS je obnovuje asi jednou za sekundu). U audioknihy postup kapitoly. Ovládání je v přehrávači na zamčené obrazovce.':
      'Co gra, a pod spodem świecące słupki w rytm (iOS odświeża je mniej więcej raz na sekundę). Przy audiobookach postęp rozdziału. Sterowanie jest w odtwarzaczu na zablokowanym ekranie.',
  'Zmenšování souborů':
      'Zmniejszanie plików',
  'Průběh převodu v Úspoře místa.':
      'Postęp konwersji w Oszczędzaniu miejsca.',
  'Která krátká oznámení se mají ukazovat. Chybová hlášení se ukážou vždy.':
      'Które krótkie powiadomienia pokazywać. Błędy są pokazywane zawsze.',
  'Složka Nightwave v telefonu':
      'Folder Nightwave w telefonie',
  'Aby se rádia a audioknihy daly kopírovat ve velkém, může mít Nightwave vlastní složku přímo v úložišti telefonu. Android k tomu chce povolit přístup ke všem souborům. Bez toho aplikace funguje taky, jen se soubory přidávají po jednom.':
      'Aby można było kopiować wiele stacji i audiobooków naraz, Nightwave może mieć własny folder w pamięci telefonu. Android wymaga do tego dostępu do wszystkich plików. Aplikacja działa też bez tego, wtedy dodajesz pliki pojedynczo.',
  'Teď ne':
      'Nie teraz',
  'Povolit':
      'Zezwól',
  'Povolit složku Nightwave v telefonu':
      'Zezwól na folder Nightwave w telefonie',
  'Hraje':
      'Gra',
  'SLOŽKY S RÁDII':
      'FOLDERY STACJI',
  'Vybráno':
      'Wybrano',
  'Spravovat složky a rádia':
      'Zarządzaj folderami i stacjami',
  'STANICE · {0}':
      'STACJE · {0}',
  'Živě':
      'Na żywo',
  'Naladěno':
      'Dostrojona',
  'Spravovat audioknihy':
      'Zarządzaj audiobookami',
  'KAPITOLY · {0}':
      'ROZDZIAŁY · {0}',
  'Dohráno · {0}':
      'Ukończono · {0}',
  'Rozposloucháno · méně než minuta':
      'Rozpoczęto · mniej niż minuta',
  'Rozposloucháno · {0} min':
      'Rozpoczęto · {0} min',
  'Posloucháš':
      'Słuchasz',
  'Pozastaveno':
      'Wstrzymano',
  'Tmavý':
      'Ciemny',
  'Světlý':
      'Jasny',
  'Západ slunce':
      'Zachód słońca',
  'Chrom':
      'Chrom',
  'Liquid Glass':
      'Liquid Glass',
  'Miami 84':
      'Miami 84',
  'Vaporwave':
      'Vaporwave',
  'Jantarový terminál':
      'Bursztynowy terminal',
  'Kapesní konzole':
      'Konsola kieszonkowa',
  'Kancelář 95':
      'Biuro 95',
  'Kazeťák':
      'Boombox',
  'prázdná':
      'pusta',
  'Ladím…':
      'Strojenie…',
  'Chvilku strpení':
      'Chwileczkę',
  'Ticho v éteru':
      'Cisza w eterze',
  'LADÍM':
      'STROJENIE',
  'ŽIVĚ':
      'NA ŻYWO',
  'VYPNUTO':
      'WYŁĄCZONE',
  'zbývá {0}':
      'zostało {0}',
  'Klepni a přidej první rádia':
      'Dotknij, aby dodać pierwsze stacje',
  'LADÍM STANICI…':
      'STROJENIE…',
  'NORMÁL':
      'NORMALNY',
  'Sloupce':
      'Słupki',
  'Mono':
      'Mono',
  'Stereo':
      'Stereo',
  'Ručičky':
      'Wskazówki',
  'Matice':
      'Matryca',
  'Zrcadlo':
      'Lustro',
  'Elektrika':
      'Elektryczność',
  'Osciloskop':
      'Oscyloskop',
  'Historie':
      'Historia',
  'Vodopád':
      'Wodospad',
  'Vlna':
      'Fala',
  'Kazeta':
      'Kaseta',
  'Částice':
      'Cząsteczki',
  'Plameny':
      'Płomienie',
  'Klasická':
      'Klasyczne',
  'Podle tématu':
      'Jak motyw',
  'Neon':
      'Neon',
  'Oheň':
      'Ogień',
  'Led':
      'Lód',
  'Fosfor':
      'Fosfor',
  'Jantar':
      'Bursztyn',
  'Synthwave':
      'Synthwave',
  'Duha':
      'Tęcza',
  'Bílá':
      'Biały',
  'Vír':
      'Wir',
  'Kaleidoskop':
      'Kalejdoskop',
  'Tunel':
      'Tunel',
  'Plazma':
      'Plazma',
  'Hvězdy':
      'Gwiazdy',
  'Geiss kruh':
      'Geiss pierścień',
  'Geiss vlny':
      'Geiss fale',
  'Geiss paprsky':
      'Geiss promienie',
  'Spirála':
      'Spirala',
  'Ohňostroj':
      'Fajerwerki',
  'Vlnky':
      'Kręgi na wodzie',
  'Spektrum':
      'Widmo',
  'Květ':
      'Kwiat',
  'Laser':
      'Laser',
  'Čekám na rozbor zvuku…':
      'Czekam na analizę dźwięku…',
  'Vybrat audioknihu':
      'Wybierz audiobook',
  'Vybrat složku s rádii':
      'Wybierz folder stacji',
  'RYCHLOST ČTENÍ':
      'SZYBKOŚĆ CZYTANIA',
  'pomalu':
      'wolno',
  'Rádia':
      'Radio',
  'Knihy':
      'Książki',
  'SLOŽKY':
      'FOLDERY',
  'Nastavení':
      'Ustawienia',
  'NASTAVENÍ':
      'USTAWIENIA',
  'Přidat soubory…':
      'Dodaj pliki…',
  'Otevřít složku':
      'Otwórz folder',
  'Ukázat ve složce':
      'Pokaż w folderze',
  'Přehrát':
      'Odtwórz',
  'Přetáhni sem soubory nebo celou složku s hudbou.':
      'Przeciągnij tu pliki lub cały folder z muzyką.',
  'Pusť a přidám do audioknih':
      'Upuść, aby dodać do audiobooków',
  'Pusť a přidám do rádií':
      'Upuść, aby dodać do radia',
  'rychle':
      'szybko',
  'Normální rychlost':
      'Normalna szybkość',
  'Šum při ladění':
      'Szum przy strojeniu',
  'ŠUM PŘI LADĚNÍ':
      'SZUM PRZY STROJENIU',
  'Šum při přepínání stanic':
      'Szum przy zmianie stacji',
  'Hlasitost šumu':
      'Głośność szumu',
  'Krátké zašumění jako u starého rádia. Když ho vypneš, stanice se přepnou rychle a potichu.':
      'Krótki szum jak w starym radiu. Gdy go wyłączysz, stacje zmieniają się szybko i po cichu.',
  'Vypnutý':
      'Wyłączony',
  'HOTOVO':
      'GOTOWE',
  'ušetřeno {0}':
      'zaoszczędzono {0}',
  'Audioknihy zmenšeny':
      'Audiobooki zmniejszone',
  'Rádia zmenšena':
      'Stacje zmniejszone',
  'Zmenšuji audioknihy':
      'Zmniejszam audiobooki',
  'Zmenšuji rádia':
      'Zmniejszam stacje',
  'NIGHTWAVE · ÚSPORA MÍSTA':
      'NIGHTWAVE · OSZCZĘDZANIE MIEJSCA',
  'NIGHTWAVE · AUDIOKNIHA':
      'NIGHTWAVE · AUDIOBOOK',
  'POZASTAVENO':
      'WSTRZYMANO',
};

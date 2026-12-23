/// Spanelsky podle ceskych textu.
const esTexts = <String, String>{
  'Název video vizualizace':
      'Nombre de la visualización de vídeo',
  'Název vizualizéru při přepnutí':
      'Nombre del visualizador al cambiar',
  'Vysvětlení NORMÁL / NONSTOP':
      'Explicación NORMAL / NONSTOP',
  'Předvolby (uložení, smazání, nápověda)':
      'Memorias (guardadas, borradas, ayuda)',
  'Přidání souborů do knihovny':
      'Archivos añadidos a la biblioteca',
  '{0} · nezačato':
      '{0} · sin empezar',
  '{0} · dočteno':
      '{0} · terminado',
  'Kapitola {0} z {1}':
      'Capítulo {0} de {1}',
  'KAPITOLA {0}/{1}':
      'CAPÍTULO {0}/{1}',
  'LADÍM…':
      'SINTONIZANDO…',
  'Zadej název':
      'Escribe un nombre',
  'Název obsahuje nepovolený znak':
      'El nombre contiene un carácter no permitido',
  'Tento název je rezervovaný':
      'Este nombre está reservado',
  'Složka už existuje':
      'La carpeta ya existe',
  '1 stanice':
      '1 emisora',
  '{0} stanice':
      '{0} emisoras',
  '{0} stanic':
      '{0} emisoras',
  '1 kapitola':
      '1 capítulo',
  '{0} kapitoly':
      '{0} capítulos',
  '{0} kapitol':
      '{0} capítulos',
  'HE-AAC 64 kb/s, na mluvené slovo ideální':
      'HE-AAC 64 kbit/s, ideal para voz',
  'Vysoká':
      'Alta',
  'AAC 192 kb/s, prakticky stejná':
      'AAC 192 kbit/s, prácticamente igual',
  'Dobrá':
      'Buena',
  'AAC 160 kb/s, rozdíl těžko poznáš':
      'AAC 160 kbit/s, difícil de distinguir',
  'Úsporná':
      'Compacta',
  'AAC 128 kb/s, dobrá':
      'AAC 128 kbit/s, buena',
  'Malá':
      'Pequeña',
  'AAC 96 kb/s, na mluvené slovo stačí':
      'AAC 96 kbit/s, suficiente para voz',
  'Stejná':
      'Igual',
  'AAC 256 kb/s, k nerozeznání':
      'AAC 256 kbit/s, indistinguible',
  'HE-AAC 64 kb/s, na rádio stačí':
      'HE-AAC 64 kbit/s, suficiente para la radio',
  'Zastaveno':
      'Detenido',
  'Hotovo':
      'Listo',
  'Rádio':
      'Radio',
  'Nightwave':
      'Nightwave',
  'Nightwave Žár':
      'Nightwave Brasa',
  'Nightwave Smaragd':
      'Nightwave Esmeralda',
  'Nightwave Ledovec':
      'Nightwave Glaciar',
  'Nightwave Soumrak':
      'Nightwave Crepúsculo',
  'Nightwave Miami':
      'Nightwave Miami',
  'Nightwave Jantar':
      'Nightwave Ámbar',
  'Nightwave Chrom':
      'Nightwave Cromo',
  'Kontejner rezavý':
      'Contenedor oxidado',
  'Kontejner modrý':
      'Contenedor azul',
  'Kontejner oranžový':
      'Contenedor naranja',
  'Kontejner zelený':
      'Contenedor verde',
  'PŘEJEĎ DO STRANY: DALŠÍ EFEKT · DOLŮ: ZPĚT':
      'DESLIZA DE LADO: SIGUIENTE EFECTO · ABAJO: VOLVER',
  'PŘETÁHNI DO STRANY: DALŠÍ EFEKT · ESC: ZPĚT':
      'ARRASTRA DE LADO: SIGUIENTE EFECTO · ESC: VOLVER',
  'Zahřívám elektronky…':
      'Calentando las válvulas…',
  'Přidat knihy':
      'Añadir libros',
  'Přidat rádia':
      'Añadir emisoras',
  'Nonstop: rádio hraje dál, i když pustíš hudbu v jiné aplikaci':
      'Nonstop: la radio sigue sonando aunque pongas música en otra app',
  'Normál: jiná hudební aplikace rádio zastaví':
      'Normal: otra app de música detiene la radio',
  'Kanál: ':
      'Canal: ',
  'Žádná stanice':
      'Ninguna emisora',
  'FM {0} · ladím…':
      'FM {0} · sintonizando…',
  'Vizualizér: {0}':
      'Visualizador: {0}',
  'Podrž tlačítko a uloží se sem právě naladěná stanice':
      'Mantén pulsado el botón para guardar aquí la emisora actual',
  'Nejdřív nalaď stanici':
      'Primero sintoniza una emisora',
  'Uloženo na předvolbu {0}':
      'Guardada en la memoria {0}',
  'Předvolba {0} vymazána':
      'Memoria {0} borrada',
  'KAPITOLA':
      'CAPÍTULO',
  'ŽÁDNÁ KNIHA':
      'SIN LIBRO',
  'PRÁZDNÁ KNIHA':
      'LIBRO VACÍO',
  'Klepni a přidej audioknihu':
      'Toca para añadir un audiolibro',
  'Klepni a přidej kapitoly':
      'Toca para añadir capítulos',
  'Kapitola: ':
      'Capítulo: ',
  'Žádná kapitola':
      'Ningún capítulo',
  'bez kapitol':
      'sin capítulos',
  'kapitola {0} z {1}':
      'capítulo {0} de {1}',
  'Nová audiokniha':
      'Nuevo audiolibro',
  'Nová složka':
      'Nueva carpeta',
  'Název knihy':
      'Título del libro',
  'Třeba Itálie nebo Noc':
      'Por ejemplo Italia o Noche',
  'Složku nelze vytvořit: {0}':
      'No se pudo crear la carpeta: {0}',
  'AUDIOKNIHY':
      'AUDIOLIBROS',
  'RÁDIA':
      'RADIO',
  'Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.':
      'Aquí no hay nada todavía. Crea tu primer libro y añade capítulos.',
  'Zatím tu nic není. Založ první složku a nahraj do ní rádia.':
      'Aquí no hay nada todavía. Crea tu primera carpeta y añade emisoras.',
  'Přidána 1 kapitola':
      '1 capítulo añadido',
  'Přidáno kapitol: {0}':
      'Capítulos añadidos: {0}',
  'Přidáno 1 rádio':
      '1 emisora añadida',
  'Přidáno rádií: {0}':
      'Emisoras añadidas: {0}',
  'Import selhal: {0}':
      'Error al importar: {0}',
  'Přejmenovat složku':
      'Cambiar nombre de la carpeta',
  'Nelze přejmenovat: {0}':
      'No se pudo cambiar el nombre: {0}',
  'Smazat knihu „{0}“?':
      '¿Eliminar el libro “{0}”?',
  'Smazat složku „{0}“?':
      '¿Eliminar la carpeta “{0}”?',
  'Smažou se všechny kapitoly ({0}). Tohle nejde vrátit.':
      'Se eliminarán todos los capítulos ({0}). No se puede deshacer.',
  'Smažou se i všechna rádia v ní ({0}). Tohle nejde vrátit.':
      'También se eliminarán todas sus emisoras ({0}). No se puede deshacer.',
  'Smazat kapitolu „{0}“?':
      '¿Eliminar el capítulo “{0}”?',
  'Smazat rádio „{0}“?':
      '¿Eliminar la emisora “{0}”?',
  'Soubor se smaže z telefonu. Tohle nejde vrátit.':
      'El archivo se eliminará del teléfono. No se puede deshacer.',
  'Soubor se smaže z počítače. Tohle nejde vrátit.':
      'El archivo se eliminará del ordenador. No se puede deshacer.',
  'Přejmenovat':
      'Cambiar nombre',
  'Smazat složku':
      'Eliminar carpeta',
  'Kniha je prázdná. Přidej kapitoly (MP3, M4B, M4A). Seřadí se podle názvu a čísel.':
      'El libro está vacío. Añade capítulos (MP3, M4B, M4A). Se ordenan por nombre y número.',
  'Složka je prázdná. Přidej MP3 nebo FLAC soubory, každý soubor bude jedno rádio.':
      'La carpeta está vacía. Añade archivos MP3 o FLAC, cada archivo será una emisora.',
  'Přidat kapitoly':
      'Añadir capítulos',
  'Přidat rádia (MP3, FLAC)':
      'Añadir emisoras (MP3, FLAC)',
  'Tip: audioknihy jsou v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      'Consejo: los audiolibros están en la app Archivos, en En mi iPhone > NIGHTWAVE > {0}.',
  'Tip: rádia jsou vidět i v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      'Consejo: las emisoras también están en la app Archivos, en En mi iPhone > NIGHTWAVE > {0}.',
  'Tip: všechno je ve složce {0}.':
      'Consejo: todo está en la carpeta {0}.',
  'Každá podsložka v {0} je jedna kniha, kapitoly se řadí podle názvu a čísel (2 je před 10). Aplikace si u každé knihy pamatuje kapitolu a místo, kde jsi skončil.':
      'Cada subcarpeta de {0} es un libro, los capítulos se ordenan por nombre y número (2 antes que 10). La app recuerda el capítulo y el punto de cada libro.',
  'Složky a soubory můžeš do {0} kopírovat ve velkém. Název a obrázek rádia se berou z tagů souboru.':
      'Puedes copiar carpetas y muchos archivos a la vez en {0}. El nombre y la imagen de la emisora salen de las etiquetas del archivo.',
  'Otevřít složku Nightwave':
      'Abrir la carpeta Nightwave',
  'ÚSPORA MÍSTA':
      'AHORRAR ESPACIO',
  'Živá aktivita':
      'Actividad en directo',
  'Průběh převodu i na zamčené obrazovce a v Dynamic Islandu.':
      'Progreso también en la pantalla bloqueada y en la Dynamic Island.',
  'Převod běží v telefonu, hodina zvuku trvá zhruba minutu. Nech aplikaci otevřenou (nebo ať hraje rádio). Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      'La conversión se hace en el teléfono, una hora de audio tarda más o menos un minuto. Deja la app abierta (o la radio sonando). Se conservan nombres, imágenes, frecuencias, memorias y el progreso de los capítulos.',
  'Převod běží v počítači. Nech aplikaci otevřenou. Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      'La conversión se hace en el ordenador. Deja la app abierta. Se conservan nombres, imágenes, frecuencias, memorias y el progreso de los capítulos.',
  'Zmenšit audioknihy?':
      '¿Reducir los audiolibros?',
  'Zmenšit rádia?':
      '¿Reducir las emisoras?',
  'Všechny audioknihy se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      'Todos los audiolibros se convertirán a {0}. Los originales se eliminan tras una conversión correcta y no se puede deshacer. Los archivos que ya son pequeños se omiten.',
  'Všechna rádia se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      'Todas las emisoras se convertirán a {0}. Los originales se eliminan tras una conversión correcta y no se puede deshacer. Los archivos que ya son pequeños se omiten.',
  'Zrušit':
      'Cancelar',
  'Zmenšit':
      'Reducir',
  'Počkej, převádí se rádia':
      'Espera, se están convirtiendo las emisoras',
  'Počkej, převádí se audioknihy':
      'Espera, se están convirtiendo los audiolibros',
  'Žádné audioknihy':
      'Ningún audiolibro',
  'Žádná rádia':
      'Ninguna emisora',
  'Zmenšit audioknihy':
      'Reducir audiolibros',
  'Zmenšit rádia':
      'Reducir emisoras',
  'Naposledy ušetřeno {0} ({1} souborů).':
      'La última vez se ahorraron {0} ({1} archivos).',
  'Převádím {0} z {1}: {2} ({3})':
      'Convirtiendo {0} de {1}: {2} ({3})',
  'Zatím ušetřeno {0}. Velké soubory trvají déle, malé a už úsporné se přeskočí hned.':
      'De momento {0} ahorrados. Los archivos grandes tardan más, los pequeños se omiten enseguida.',
  'Zastavit po tomto souboru':
      'Parar después de este archivo',
  'DYNAMIKA':
      'DINÁMICA',
  'Klidná':
      'Tranquila',
  'Divoká':
      'Salvaje',
  'Plynulý, klidný pohyb.':
      'Movimiento suave y tranquilo.',
  'Normální reakce na hudbu.':
      'Reacción normal a la música.',
  'Využije celý rozsah, rychle poskakuje do rytmu.':
      'Usa todo el rango y salta al ritmo.',
  'BARVY':
      'COLORES',
  'ROZBOR ZVUKU':
      'ANÁLISIS DE SONIDO',
  'Zatím žádná rádia.':
      'Todavía no hay emisoras.',
  'Hotovo: všech {0} skladeb je rozebraných.':
      'Listo: las {0} pistas están analizadas.',
  'Rozebírám na pozadí: {0} z {1} hotovo…':
      'Analizando en segundo plano: {0} de {1}…',
  'Rozebráno {0} z {1}. Zbytek se nepovedl.':
      'Analizadas {0} de {1}. El resto falló.',
  'Každé rádio se rozebere jen jednou, výsledek zůstane ve složce {0}. Když rádio smažeš nebo nahradíš, jeho rozbor se smaže sám.':
      'Cada emisora se analiza una sola vez y el resultado queda en la carpeta {0}. Si eliminas o sustituyes una emisora, su análisis también se borra.',
  'Rozebrat chybějící':
      'Analizar las que faltan',
  'Podle telefonu':
      'Como el teléfono',
  'Podle systému':
      'Como el sistema',
  'Natrvalo':
      'Fijo',
  'Uložit':
      'Guardar',
  'Smazat':
      'Eliminar',
  'VZHLED A IKONA':
      'ASPECTO E ICONO',
  'Téma':
      'Tema',
  'TÉMA':
      'TEMA',
  'Ikona aplikace':
      'Icono de la app',
  'IKONA APLIKACE':
      'ICONO DE LA APP',
  'Video vizualizace':
      'Visualización de vídeo',
  'Náhodně':
      'Aleatorio',
  'VIDEO VIZUALIZACE':
      'VISUALIZACIÓN DE VÍDEO',
  'Oznámení':
      'Avisos',
  '{0} z {1}':
      '{0} de {1}',
  'OZNÁMENÍ':
      'AVISOS',
  'Zapnutá':
      'Activada',
  'Vypnutá':
      'Desactivada',
  'ŽIVÁ AKTIVITA':
      'ACTIVIDAD EN DIRECTO',
  'Vizualizér':
      'Visualizador',
  'VIZUALIZÉR':
      'VISUALIZADOR',
  'Jazyk':
      'Idioma',
  'JAZYK':
      'IDIOMA',
  'Vzhled v tmavém režimu.':
      'Aspecto en modo oscuro.',
  'Vzhled ve světlém režimu.':
      'Aspecto en modo claro.',
  'světlý':
      'claro',
  'tmavý':
      'oscuro',
  'Světlý režim':
      'Modo claro',
  'Tmavý režim':
      'Modo oscuro',
  'Ikonu se nepodařilo změnit':
      'No se pudo cambiar el icono',
  'NEON':
      'NEON',
  'KONTEJNER':
      'CONTENEDOR',
  'Po změně ikony iPhone ukáže krátké upozornění, to je normální.':
      'Tras el cambio, el iPhone muestra un breve aviso, es normal.',
  'Ikona na ploše se může změnit až za pár vteřin.':
      'El icono de la pantalla de inicio puede tardar unos segundos en cambiar.',
  'Ikona se mění v Docku, dokud aplikace běží.':
      'El icono cambia en el Dock mientras la app está abierta.',
  'Ikona se mění na hlavním panelu, dokud aplikace běží.':
      'El icono cambia en la barra de tareas mientras la app está abierta.',
  'Často':
      'A menudo',
  'Normálně':
      'Normal',
  'Zřídka':
      'Rara vez',
  'Všechny':
      'Todos',
  'Občas':
      'A veces',
  'Ne':
      'No',
  'Windows':
      'Windows',
  'Geiss':
      'Geiss',
  'Efekt na displeji místo obrázku alba: ze starého Windows Media Playeru a z Winampu (Geiss). Zapíná se přepínačem vlevo nahoře na obrázku, klepnutím na efekt přepneš na další.':
      'Un efecto en la pantalla en lugar de la carátula: del antiguo Windows Media Player y de Winamp (Geiss). Se activa con el botón de arriba a la izquierda de la imagen, toca el efecto para pasar al siguiente.',
  'Náhodně střídat a míchat':
      'Cambiar y mezclar al azar',
  'Jako originál: efekty se samy mění do rytmu a občas se dva smíchají dohromady.':
      'Como el original: los efectos cambian al ritmo y a veces se mezclan dos.',
  'Jak často':
      'Con qué frecuencia',
  'Které efekty':
      'Qué efectos',
  'Skládání efektů na sebe':
      'Superposición de efectos',
  'Na hlavní efekt se pokládají další (Windows na Windows, Geiss na Geisse) a samy se střídají. Občas: nanejvýš jeden navíc. Často: jeden až dva.':
      'Sobre el efecto principal se ponen otros (Windows sobre Windows, Geiss sobre Geiss) y se alternan solos. A veces: como mucho uno más. A menudo: uno o dos.',
  'Ukazovat název efektu':
      'Mostrar el nombre del efecto',
  'EFEKTY (ZAČÍNÁ SE VYBRANÝM)':
      'EFECTOS (EMPIEZA POR EL ELEGIDO)',
  'EFEKT':
      'EFECTO',
  'Nightwave na zamčené obrazovce a v Dynamic Islandu. Na iPhonu musí být živé aktivity povolené (Nastavení, Nightwave, Živé aktivity).':
      'Nightwave en la pantalla bloqueada y en la Dynamic Island. Las actividades en directo deben estar permitidas en el iPhone (Ajustes, Nightwave, Actividades en directo).',
  'Přehrávání a vizualizér':
      'Reproducción y visualizador',
  'Co hraje a pod tím svítící sloupce vizualizéru do rytmu (iOS je obnovuje asi jednou za sekundu). U audioknihy postup kapitoly. Ovládání je v přehrávači na zamčené obrazovce.':
      'Lo que suena y debajo barras luminosas al ritmo (iOS las actualiza más o menos una vez por segundo). En los audiolibros, el progreso del capítulo. Los controles están en el reproductor de la pantalla bloqueada.',
  'Zmenšování souborů':
      'Reducción de archivos',
  'Průběh převodu v Úspoře místa.':
      'Progreso de la conversión en Ahorrar espacio.',
  'Která krátká oznámení se mají ukazovat. Chybová hlášení se ukážou vždy.':
      'Qué avisos breves mostrar. Los errores se muestran siempre.',
  'Složka Nightwave v telefonu':
      'Carpeta Nightwave en el teléfono',
  'Aby se rádia a audioknihy daly kopírovat ve velkém, může mít Nightwave vlastní složku přímo v úložišti telefonu. Android k tomu chce povolit přístup ke všem souborům. Bez toho aplikace funguje taky, jen se soubory přidávají po jednom.':
      'Para copiar muchas emisoras y audiolibros a la vez, Nightwave puede tener su propia carpeta en el almacenamiento del teléfono. Android pide para ello acceso a todos los archivos. La app también funciona sin eso, solo que añades los archivos uno a uno.',
  'Teď ne':
      'Ahora no',
  'Povolit':
      'Permitir',
  'Povolit složku Nightwave v telefonu':
      'Permitir la carpeta Nightwave en el teléfono',
  'Hraje':
      'Sonando',
  'SLOŽKY S RÁDII':
      'CARPETAS DE EMISORAS',
  'Vybráno':
      'Seleccionado',
  'Spravovat složky a rádia':
      'Gestionar carpetas y emisoras',
  'STANICE · {0}':
      'EMISORAS · {0}',
  'Živě':
      'En directo',
  'Naladěno':
      'Sintonizada',
  'Spravovat audioknihy':
      'Gestionar audiolibros',
  'KAPITOLY · {0}':
      'CAPÍTULOS · {0}',
  'Dohráno · {0}':
      'Terminado · {0}',
  'Rozposloucháno · méně než minuta':
      'Empezado · menos de un minuto',
  'Rozposloucháno · {0} min':
      'Empezado · {0} min',
  'Posloucháš':
      'Escuchando',
  'Pozastaveno':
      'En pausa',
  'Tmavý':
      'Oscuro',
  'Světlý':
      'Claro',
  'Západ slunce':
      'Atardecer',
  'Chrom':
      'Cromo',
  'Liquid Glass':
      'Liquid Glass',
  'Miami 84':
      'Miami 84',
  'Vaporwave':
      'Vaporwave',
  'Jantarový terminál':
      'Terminal ámbar',
  'Kapesní konzole':
      'Consola de bolsillo',
  'Kancelář 95':
      'Oficina 95',
  'Kazeťák':
      'Radiocasete',
  'prázdná':
      'vacía',
  'Ladím…':
      'Sintonizando…',
  'Chvilku strpení':
      'Un momento',
  'Ticho v éteru':
      'Silencio de radio',
  'LADÍM':
      'SINTONÍA',
  'ŽIVĚ':
      'EN DIRECTO',
  'VYPNUTO':
      'APAGADO',
  'zbývá {0}':
      'quedan {0}',
  'Klepni a přidej první rádia':
      'Toca para añadir tus primeras emisoras',
  'LADÍM STANICI…':
      'SINTONIZANDO…',
  'NORMÁL':
      'NORMAL',
  'Sloupce':
      'Barras',
  'Mono':
      'Mono',
  'Stereo':
      'Stereo',
  'Ručičky':
      'Agujas',
  'Matice':
      'Matriz',
  'Zrcadlo':
      'Espejo',
  'Elektrika':
      'Eléctrico',
  'Osciloskop':
      'Osciloscopio',
  'Historie':
      'Historial',
  'Vodopád':
      'Cascada',
  'Vlna':
      'Onda',
  'Kazeta':
      'Casete',
  'Částice':
      'Partículas',
  'Plameny':
      'Llamas',
  'Klasická':
      'Clásico',
  'Podle tématu':
      'Según el tema',
  'Neon':
      'Neon',
  'Oheň':
      'Fuego',
  'Led':
      'Hielo',
  'Fosfor':
      'Fósforo',
  'Jantar':
      'Ámbar',
  'Synthwave':
      'Synthwave',
  'Duha':
      'Arcoíris',
  'Bílá':
      'Blanco',
  'Vír':
      'Remolino',
  'Kaleidoskop':
      'Caleidoscopio',
  'Tunel':
      'Túnel',
  'Plazma':
      'Plasma',
  'Hvězdy':
      'Estrellas',
  'Geiss kruh':
      'Geiss anillo',
  'Geiss vlny':
      'Geiss olas',
  'Geiss paprsky':
      'Geiss rayos',
  'Spirála':
      'Espiral',
  'Ohňostroj':
      'Fuegos artificiales',
  'Vlnky':
      'Ondas',
  'Spektrum':
      'Espectro',
  'Květ':
      'Flor',
  'Laser':
      'Laser',
  'Čekám na rozbor zvuku…':
      'Esperando el análisis de sonido…',
  'Vybrat audioknihu':
      'Elegir un audiolibro',
  'Vybrat složku s rádii':
      'Elegir una carpeta de emisoras',
  'RYCHLOST ČTENÍ':
      'VELOCIDAD DE LECTURA',
  'pomalu':
      'lento',
  'Rádia':
      'Radio',
  'Knihy':
      'Libros',
  'SLOŽKY':
      'CARPETAS',
  'Nastavení':
      'Ajustes',
  'NASTAVENÍ':
      'AJUSTES',
  'Přidat soubory…':
      'Añadir archivos…',
  'Otevřít složku':
      'Abrir carpeta',
  'Ukázat ve složce':
      'Mostrar en la carpeta',
  'Přehrát':
      'Reproducir',
  'Přetáhni sem soubory nebo celou složku s hudbou.':
      'Suelta aquí archivos o una carpeta entera de música.',
  'Pusť a přidám do audioknih':
      'Suelta para añadir a los audiolibros',
  'Pusť a přidám do rádií':
      'Suelta para añadir a la radio',
  'rychle':
      'rápido',
  'Normální rychlost':
      'Velocidad normal',
  'Šum při ladění':
      'Ruido al sintonizar',
  'ŠUM PŘI LADĚNÍ':
      'RUIDO AL SINTONIZAR',
  'Šum při přepínání stanic':
      'Ruido al cambiar de emisora',
  'Hlasitost šumu':
      'Volumen del ruido',
  'Krátké zašumění jako u starého rádia. Když ho vypneš, stanice se přepnou rychle a potichu.':
      'Un breve ruido como en una radio antigua. Si lo desactivas, las emisoras cambian rápido y en silencio.',
  'Vypnutý':
      'Desactivado',
  'HOTOVO':
      'LISTO',
  'ušetřeno {0}':
      '{0} ahorrados',
  'Audioknihy zmenšeny':
      'Audiolibros reducidos',
  'Rádia zmenšena':
      'Emisoras reducidas',
  'Zmenšuji audioknihy':
      'Reduciendo audiolibros',
  'Zmenšuji rádia':
      'Reduciendo emisoras',
  'NIGHTWAVE · ÚSPORA MÍSTA':
      'NIGHTWAVE · AHORRO DE ESPACIO',
  'NIGHTWAVE · AUDIOKNIHA':
      'NIGHTWAVE · AUDIOLIBRO',
  'POZASTAVENO':
      'EN PAUSA',
};

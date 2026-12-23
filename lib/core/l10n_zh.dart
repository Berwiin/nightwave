/// Cinsky (zjednodusene) podle ceskych textu.
const zhTexts = <String, String>{
  'Název video vizualizace':
      '视频可视化名称',
  'Název vizualizéru při přepnutí':
      '切换时显示可视化器名称',
  'Vysvětlení NORMÁL / NONSTOP':
      '普通 / NONSTOP 说明',
  'Předvolby (uložení, smazání, nápověda)':
      '预设（保存、清除、提示）',
  'Přidání souborů do knihovny':
      '添加到资料库的文件',
  '{0} · nezačato':
      '{0} · 未开始',
  '{0} · dočteno':
      '{0} · 已听完',
  'Kapitola {0} z {1}':
      '第 {0} 章，共 {1} 章',
  'KAPITOLA {0}/{1}':
      '章节 {0}/{1}',
  'LADÍM…':
      '调台中…',
  'Zadej název':
      '请输入名称',
  'Název obsahuje nepovolený znak':
      '名称包含不允许的字符',
  'Tento název je rezervovaný':
      '此名称已被保留',
  'Složka už existuje':
      '文件夹已存在',
  '1 stanice':
      '1 个电台',
  '{0} stanice':
      '{0} 个电台',
  '{0} stanic':
      '{0} 个电台',
  '1 kapitola':
      '1 章',
  '{0} kapitoly':
      '{0} 章',
  '{0} kapitol':
      '{0} 章',
  'HE-AAC 64 kb/s, na mluvené slovo ideální':
      'HE-AAC 64 kbps，适合人声',
  'Vysoká':
      '高',
  'AAC 192 kb/s, prakticky stejná':
      'AAC 192 kbps，几乎相同',
  'Dobrá':
      '良好',
  'AAC 160 kb/s, rozdíl těžko poznáš':
      'AAC 160 kbps，很难听出差别',
  'Úsporná':
      '节省',
  'AAC 128 kb/s, dobrá':
      'AAC 128 kbps，良好',
  'Malá':
      '小',
  'AAC 96 kb/s, na mluvené slovo stačí':
      'AAC 96 kbps，人声足够',
  'Stejná':
      '相同',
  'AAC 256 kb/s, k nerozeznání':
      'AAC 256 kbps，无法分辨',
  'HE-AAC 64 kb/s, na rádio stačí':
      'HE-AAC 64 kbps，电台足够',
  'Zastaveno':
      '已停止',
  'Hotovo':
      '完成',
  'Rádio':
      '电台',
  'Nightwave':
      'Nightwave',
  'Nightwave Žár':
      'Nightwave 余烬',
  'Nightwave Smaragd':
      'Nightwave 翡翠',
  'Nightwave Ledovec':
      'Nightwave 冰川',
  'Nightwave Soumrak':
      'Nightwave 暮光',
  'Nightwave Miami':
      'Nightwave Miami',
  'Nightwave Jantar':
      'Nightwave 琥珀',
  'Nightwave Chrom':
      'Nightwave 铬色',
  'Kontejner rezavý':
      '生锈集装箱',
  'Kontejner modrý':
      '蓝色集装箱',
  'Kontejner oranžový':
      '橙色集装箱',
  'Kontejner zelený':
      '绿色集装箱',
  'PŘEJEĎ DO STRANY: DALŠÍ EFEKT · DOLŮ: ZPĚT':
      '左右滑动：下一个效果 · 下滑：返回',
  'PŘETÁHNI DO STRANY: DALŠÍ EFEKT · ESC: ZPĚT':
      '左右拖动：下一个效果 · ESC：返回',
  'Zahřívám elektronky…':
      '电子管预热中…',
  'Přidat knihy':
      '添加有声书',
  'Přidat rádia':
      '添加电台',
  'Nonstop: rádio hraje dál, i když pustíš hudbu v jiné aplikaci':
      'NONSTOP：即使在其他应用播放音乐，电台也会继续',
  'Normál: jiná hudební aplikace rádio zastaví':
      '普通：其他音乐应用会停止电台',
  'Kanál: ':
      '频道：',
  'Žádná stanice':
      '没有电台',
  'FM {0} · ladím…':
      'FM {0} · 调台中…',
  'Vizualizér: {0}':
      '可视化器：{0}',
  'Podrž tlačítko a uloží se sem právě naladěná stanice':
      '按住按钮可将当前电台保存到这里',
  'Nejdřív nalaď stanici':
      '请先调到一个电台',
  'Uloženo na předvolbu {0}':
      '已保存到预设 {0}',
  'Předvolba {0} vymazána':
      '预设 {0} 已清除',
  'KAPITOLA':
      '章节',
  'ŽÁDNÁ KNIHA':
      '没有书',
  'PRÁZDNÁ KNIHA':
      '空书',
  'Klepni a přidej audioknihu':
      '点按添加有声书',
  'Klepni a přidej kapitoly':
      '点按添加章节',
  'Kapitola: ':
      '章节：',
  'Žádná kapitola':
      '没有章节',
  'bez kapitol':
      '没有章节',
  'kapitola {0} z {1}':
      '第 {0} 章，共 {1} 章',
  'Nová audiokniha':
      '新建有声书',
  'Nová složka':
      '新建文件夹',
  'Název knihy':
      '书名',
  'Třeba Itálie nebo Noc':
      '例如：意大利 或 夜晚',
  'Složku nelze vytvořit: {0}':
      '无法创建文件夹：{0}',
  'AUDIOKNIHY':
      '有声书',
  'RÁDIA':
      '电台',
  'Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.':
      '这里还没有内容。创建第一本书并添加章节。',
  'Zatím tu nic není. Založ první složku a nahraj do ní rádia.':
      '这里还没有内容。创建第一个文件夹并添加电台。',
  'Přidána 1 kapitola':
      '已添加 1 章',
  'Přidáno kapitol: {0}':
      '已添加章节：{0}',
  'Přidáno 1 rádio':
      '已添加 1 个电台',
  'Přidáno rádií: {0}':
      '已添加电台：{0}',
  'Import selhal: {0}':
      '导入失败：{0}',
  'Přejmenovat složku':
      '重命名文件夹',
  'Nelze přejmenovat: {0}':
      '无法重命名：{0}',
  'Smazat knihu „{0}“?':
      '删除有声书“{0}”？',
  'Smazat složku „{0}“?':
      '删除文件夹“{0}”？',
  'Smažou se všechny kapitoly ({0}). Tohle nejde vrátit.':
      '将删除所有章节（{0}）。此操作无法撤销。',
  'Smažou se i všechna rádia v ní ({0}). Tohle nejde vrátit.':
      '其中的所有电台也会被删除（{0}）。此操作无法撤销。',
  'Smazat kapitolu „{0}“?':
      '删除章节“{0}”？',
  'Smazat rádio „{0}“?':
      '删除电台“{0}”？',
  'Soubor se smaže z telefonu. Tohle nejde vrátit.':
      '文件将从手机中删除。此操作无法撤销。',
  'Soubor se smaže z počítače. Tohle nejde vrátit.':
      '文件将从电脑中删除。此操作无法撤销。',
  'Přejmenovat':
      '重命名',
  'Smazat složku':
      '删除文件夹',
  'Kniha je prázdná. Přidej kapitoly (MP3, M4B, M4A). Seřadí se podle názvu a čísel.':
      '这本书是空的。请添加章节（MP3、M4B、M4A），按名称和编号排序。',
  'Složka je prázdná. Přidej MP3 nebo FLAC soubory, každý soubor bude jedno rádio.':
      '文件夹是空的。请添加 MP3 或 FLAC 文件，每个文件就是一个电台。',
  'Přidat kapitoly':
      '添加章节',
  'Přidat rádia (MP3, FLAC)':
      '添加电台（MP3、FLAC）',
  'Tip: audioknihy jsou v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      '提示：有声书位于“文件”应用的 我的 iPhone > NIGHTWAVE > {0}。',
  'Tip: rádia jsou vidět i v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.':
      '提示：电台也位于“文件”应用的 我的 iPhone > NIGHTWAVE > {0}。',
  'Tip: všechno je ve složce {0}.':
      '提示：所有内容都在文件夹 {0} 中。',
  'Každá podsložka v {0} je jedna kniha, kapitoly se řadí podle názvu a čísel (2 je před 10). Aplikace si u každé knihy pamatuje kapitolu a místo, kde jsi skončil.':
      '{0} 中的每个子文件夹是一本书，章节按名称和编号排序（2 在 10 之前）。应用会记住每本书的章节和位置。',
  'Složky a soubory můžeš do {0} kopírovat ve velkém. Název a obrázek rádia se berou z tagů souboru.':
      '可以把文件夹和文件批量复制到 {0}。电台的名称和图片取自文件标签。',
  'Otevřít složku Nightwave':
      '打开 Nightwave 文件夹',
  'ÚSPORA MÍSTA':
      '节省空间',
  'Živá aktivita':
      '实时活动',
  'Průběh převodu i na zamčené obrazovce a v Dynamic Islandu.':
      '在锁定屏幕和灵动岛上也显示进度。',
  'Převod běží v telefonu, hodina zvuku trvá zhruba minutu. Nech aplikaci otevřenou (nebo ať hraje rádio). Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      '转换在手机上进行，一小时音频大约需要一分钟。请保持应用打开（或让电台播放）。名称、图片、频率、预设和章节进度都会保留。',
  'Převod běží v počítači. Nech aplikaci otevřenou. Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.':
      '转换在电脑上进行。请保持应用打开。名称、图片、频率、预设和章节进度都会保留。',
  'Zmenšit audioknihy?':
      '压缩有声书？',
  'Zmenšit rádia?':
      '压缩电台？',
  'Všechny audioknihy se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      '所有有声书将转换为 {0}。转换成功后原文件会被删除，无法撤销。已经很小的文件会跳过。',
  'Všechna rádia se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.':
      '所有电台将转换为 {0}。转换成功后原文件会被删除，无法撤销。已经很小的文件会跳过。',
  'Zrušit':
      '取消',
  'Zmenšit':
      '压缩',
  'Počkej, převádí se rádia':
      '请稍候，正在转换电台',
  'Počkej, převádí se audioknihy':
      '请稍候，正在转换有声书',
  'Žádné audioknihy':
      '没有有声书',
  'Žádná rádia':
      '没有电台',
  'Zmenšit audioknihy':
      '压缩有声书',
  'Zmenšit rádia':
      '压缩电台',
  'Naposledy ušetřeno {0} ({1} souborů).':
      '上次节省了 {0}（{1} 个文件）。',
  'Převádím {0} z {1}: {2} ({3})':
      '正在转换 {0}/{1}：{2}（{3}）',
  'Zatím ušetřeno {0}. Velké soubory trvají déle, malé a už úsporné se přeskočí hned.':
      '目前已节省 {0}。大文件耗时较长，小文件会立即跳过。',
  'Zastavit po tomto souboru':
      '完成此文件后停止',
  'DYNAMIKA':
      '动态',
  'Klidná':
      '平静',
  'Divoká':
      '狂野',
  'Plynulý, klidný pohyb.':
      '平滑、平静的动作。',
  'Normální reakce na hudbu.':
      '对音乐的正常反应。',
  'Využije celý rozsah, rychle poskakuje do rytmu.':
      '使用全部范围，随节拍跳动。',
  'BARVY':
      '颜色',
  'ROZBOR ZVUKU':
      '声音分析',
  'Zatím žádná rádia.':
      '还没有电台。',
  'Hotovo: všech {0} skladeb je rozebraných.':
      '完成：全部 {0} 首已分析。',
  'Rozebírám na pozadí: {0} z {1} hotovo…':
      '后台分析中：已完成 {0}/{1}…',
  'Rozebráno {0} z {1}. Zbytek se nepovedl.':
      '已分析 {0}/{1}，其余失败。',
  'Každé rádio se rozebere jen jednou, výsledek zůstane ve složce {0}. Když rádio smažeš nebo nahradíš, jeho rozbor se smaže sám.':
      '每个电台只分析一次，结果保存在文件夹 {0} 中。删除或替换电台时，其分析也会一并删除。',
  'Rozebrat chybějící':
      '分析缺少的',
  'Podle telefonu':
      '跟随手机',
  'Podle systému':
      '跟随系统',
  'Natrvalo':
      '固定',
  'Uložit':
      '保存',
  'Smazat':
      '删除',
  'VZHLED A IKONA':
      '外观和图标',
  'Téma':
      '主题',
  'TÉMA':
      '主题',
  'Ikona aplikace':
      '应用图标',
  'IKONA APLIKACE':
      '应用图标',
  'Video vizualizace':
      '视频可视化',
  'Náhodně':
      '随机',
  'VIDEO VIZUALIZACE':
      '视频可视化',
  'Oznámení':
      '提示',
  '{0} z {1}':
      '{0}/{1}',
  'OZNÁMENÍ':
      '提示',
  'Zapnutá':
      '开',
  'Vypnutá':
      '关',
  'ŽIVÁ AKTIVITA':
      '实时活动',
  'Vizualizér':
      '可视化器',
  'VIZUALIZÉR':
      '可视化器',
  'Jazyk':
      '语言',
  'JAZYK':
      '语言',
  'Vzhled v tmavém režimu.':
      '深色模式下的外观。',
  'Vzhled ve světlém režimu.':
      '浅色模式下的外观。',
  'světlý':
      '浅色',
  'tmavý':
      '深色',
  'Světlý režim':
      '浅色模式',
  'Tmavý režim':
      '深色模式',
  'Ikonu se nepodařilo změnit':
      '无法更改图标',
  'NEON':
      'NEON',
  'KONTEJNER':
      '集装箱',
  'Po změně ikony iPhone ukáže krátké upozornění, to je normální.':
      '更改图标后 iPhone 会显示简短提示，这是正常的。',
  'Ikona na ploše se může změnit až za pár vteřin.':
      '主屏幕上的图标可能需要几秒钟才会更改。',
  'Ikona se mění v Docku, dokud aplikace běží.':
      '应用运行时程序坞中的图标会改变。',
  'Ikona se mění na hlavním panelu, dokud aplikace běží.':
      '应用运行时任务栏上的图标会改变。',
  'Často':
      '经常',
  'Normálně':
      '普通',
  'Zřídka':
      '很少',
  'Všechny':
      '全部',
  'Občas':
      '有时',
  'Ne':
      '否',
  'Windows':
      'Windows',
  'Geiss':
      'Geiss',
  'Efekt na displeji místo obrázku alba: ze starého Windows Media Playeru a z Winampu (Geiss). Zapíná se přepínačem vlevo nahoře na obrázku, klepnutím na efekt přepneš na další.':
      '用效果代替显示屏上的专辑封面：来自旧版 Windows Media Player 和 Winamp（Geiss）。用图片左上角的开关打开，点按效果切换到下一个。',
  'Náhodně střídat a míchat':
      '随机切换和混合',
  'Jako originál: efekty se samy mění do rytmu a občas se dva smíchají dohromady.':
      '与原版一样：效果随节拍切换，有时两个会混合在一起。',
  'Jak často':
      '频率',
  'Které efekty':
      '哪些效果',
  'Skládání efektů na sebe':
      '效果叠加',
  'Na hlavní efekt se pokládají další (Windows na Windows, Geiss na Geisse) a samy se střídají. Občas: nanejvýš jeden navíc. Často: jeden až dva.':
      '在主效果上叠加更多效果（Windows 叠 Windows，Geiss 叠 Geiss）并自动轮换。有时：最多多一个。经常：一到两个。',
  'Ukazovat název efektu':
      '显示效果名称',
  'EFEKTY (ZAČÍNÁ SE VYBRANÝM)':
      '效果（从所选的开始）',
  'EFEKT':
      '效果',
  'Nightwave na zamčené obrazovce a v Dynamic Islandu. Na iPhonu musí být živé aktivity povolené (Nastavení, Nightwave, Živé aktivity).':
      '在锁定屏幕和灵动岛上显示 Nightwave。需要在 iPhone 上允许实时活动（设置、Nightwave、实时活动）。',
  'Přehrávání a vizualizér':
      '播放和可视化器',
  'Co hraje a pod tím svítící sloupce vizualizéru do rytmu (iOS je obnovuje asi jednou za sekundu). U audioknihy postup kapitoly. Ovládání je v přehrávači na zamčené obrazovce.':
      '显示正在播放的内容，下方是随节奏发光的柱条（iOS 大约每秒刷新一次）。有声书则显示章节进度。控制按钮在锁定屏幕的播放器中。',
  'Zmenšování souborů':
      '压缩文件',
  'Průběh převodu v Úspoře místa.':
      '“节省空间”中的转换进度。',
  'Která krátká oznámení se mají ukazovat. Chybová hlášení se ukážou vždy.':
      '选择要显示的简短提示。错误信息始终显示。',
  'Složka Nightwave v telefonu':
      '手机上的 Nightwave 文件夹',
  'Aby se rádia a audioknihy daly kopírovat ve velkém, může mít Nightwave vlastní složku přímo v úložišti telefonu. Android k tomu chce povolit přístup ke všem souborům. Bez toho aplikace funguje taky, jen se soubory přidávají po jednom.':
      '为了能批量复制电台和有声书，Nightwave 可以在手机存储中拥有自己的文件夹。Android 需要你允许访问所有文件。不允许也能使用，只是需要逐个添加文件。',
  'Teď ne':
      '暂不',
  'Povolit':
      '允许',
  'Povolit složku Nightwave v telefonu':
      '允许手机上的 Nightwave 文件夹',
  'Hraje':
      '播放中',
  'SLOŽKY S RÁDII':
      '电台文件夹',
  'Vybráno':
      '已选择',
  'Spravovat složky a rádia':
      '管理文件夹和电台',
  'STANICE · {0}':
      '电台 · {0}',
  'Živě':
      '直播',
  'Naladěno':
      '已调台',
  'Spravovat audioknihy':
      '管理有声书',
  'KAPITOLY · {0}':
      '章节 · {0}',
  'Dohráno · {0}':
      '已听完 · {0}',
  'Rozposloucháno · méně než minuta':
      '已开始 · 不到一分钟',
  'Rozposloucháno · {0} min':
      '已开始 · {0} 分钟',
  'Posloucháš':
      '正在听',
  'Pozastaveno':
      '已暂停',
  'Tmavý':
      '深色',
  'Světlý':
      '浅色',
  'Západ slunce':
      '日落',
  'Chrom':
      '铬色',
  'Liquid Glass':
      'Liquid Glass',
  'Miami 84':
      'Miami 84',
  'Vaporwave':
      'Vaporwave',
  'Jantarový terminál':
      '琥珀终端',
  'Kapesní konzole':
      '掌上游戏机',
  'Kancelář 95':
      '办公 95',
  'Kazeťák':
      '手提音响',
  'prázdná':
      '空',
  'Ladím…':
      '调台中…',
  'Chvilku strpení':
      '请稍候',
  'Ticho v éteru':
      '电波静默',
  'LADÍM':
      '调台中',
  'ŽIVĚ':
      '直播',
  'VYPNUTO':
      '关闭',
  'zbývá {0}':
      '剩余 {0}',
  'Klepni a přidej první rádia':
      '点按添加第一批电台',
  'LADÍM STANICI…':
      '调台中…',
  'NORMÁL':
      '普通',
  'Sloupce':
      '柱条',
  'Mono':
      'Mono',
  'Stereo':
      'Stereo',
  'Ručičky':
      '指针',
  'Matice':
      '矩阵',
  'Zrcadlo':
      '镜像',
  'Elektrika':
      '电流',
  'Osciloskop':
      '示波器',
  'Historie':
      '历史',
  'Vodopád':
      '瀑布',
  'Vlna':
      '波形',
  'Kazeta':
      '磁带',
  'Částice':
      '粒子',
  'Plameny':
      '火焰',
  'Klasická':
      '经典',
  'Podle tématu':
      '跟随主题',
  'Neon':
      'Neon',
  'Oheň':
      '火',
  'Led':
      '冰',
  'Fosfor':
      '磷光',
  'Jantar':
      '琥珀',
  'Synthwave':
      'Synthwave',
  'Duha':
      '彩虹',
  'Bílá':
      '白色',
  'Vír':
      '漩涡',
  'Kaleidoskop':
      '万花筒',
  'Tunel':
      '隧道',
  'Plazma':
      '等离子',
  'Hvězdy':
      '星星',
  'Geiss kruh':
      'Geiss 圆环',
  'Geiss vlny':
      'Geiss 波浪',
  'Geiss paprsky':
      'Geiss 光线',
  'Spirála':
      '螺旋',
  'Ohňostroj':
      '烟花',
  'Vlnky':
      '涟漪',
  'Spektrum':
      '频谱',
  'Květ':
      '花朵',
  'Laser':
      'Laser',
  'Čekám na rozbor zvuku…':
      '等待声音分析…',
  'Vybrat audioknihu':
      '选择有声书',
  'Vybrat složku s rádii':
      '选择电台文件夹',
  'RYCHLOST ČTENÍ':
      '朗读速度',
  'pomalu':
      '慢',
  'Rádia':
      '电台',
  'Knihy':
      '有声书',
  'SLOŽKY':
      '文件夹',
  'Nastavení':
      '设置',
  'NASTAVENÍ':
      '设置',
  'Přidat soubory…':
      '添加文件…',
  'Otevřít složku':
      '打开文件夹',
  'Ukázat ve složce':
      '在文件夹中显示',
  'Přehrát':
      '播放',
  'Přetáhni sem soubory nebo celou složku s hudbou.':
      '把文件或整个音乐文件夹拖到这里。',
  'Pusť a přidám do audioknih':
      '松开即可添加到有声书',
  'Pusť a přidám do rádií':
      '松开即可添加到电台',
  'rychle':
      '快',
  'Normální rychlost':
      '正常速度',
  'Šum při ladění':
      '调台噪声',
  'ŠUM PŘI LADĚNÍ':
      '调台噪声',
  'Šum při přepínání stanic':
      '切换电台时的噪声',
  'Hlasitost šumu':
      '噪声音量',
  'Krátké zašumění jako u starého rádia. Když ho vypneš, stanice se přepnou rychle a potichu.':
      '像老式收音机一样的短暂沙沙声。关闭后电台会快速安静地切换。',
  'Vypnutý':
      '关闭',
  'HOTOVO':
      '完成',
  'ušetřeno {0}':
      '已节省 {0}',
  'Audioknihy zmenšeny':
      '有声书已压缩',
  'Rádia zmenšena':
      '电台已压缩',
  'Zmenšuji audioknihy':
      '正在压缩有声书',
  'Zmenšuji rádia':
      '正在压缩电台',
  'NIGHTWAVE · ÚSPORA MÍSTA':
      'NIGHTWAVE · 节省空间',
  'NIGHTWAVE · AUDIOKNIHA':
      'NIGHTWAVE · 有声书',
  'POZASTAVENO':
      '已暂停',
};

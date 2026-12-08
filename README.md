# Аллегро

Вертикальная музыкальная ритм-игра по классике (в духе Pianista) для Android и Windows.
Играть в браузере: https://drakkkkon.github.io/Allegro/

## Порт на Godot (godot/)

Папка `godot/` — Godot 4.3: ядро игры (каталог с папками, 5 уровней, 4/6/7 дорожек, модель двух рук, рояль на сэмплах, прослушивание, рекорды). Логика уровней (`godot/core.gd`) даёт те же числа нот, что `js/game.js`. Сборка: `GODOT=/путь/к/godot sh tools/build_godot.sh apk|win` (шаблоны экспорта и Android SDK нужны; ключ подписи берётся из переменных `GODOT_ANDROID_KEYSTORE_RELEASE_*`, в репозиторий не кладётся). Пока без редактора, импорта, аккаунта, перспективы, фейда и синтезаторных голосов.

## Новое в 1.9.2

Портреты 27 композиторов (общественное достояние, источники и авторы — в `img/composers/SOURCES.txt`).

## Новое в 1.9.1

- **Редактор** (кнопка в главном меню): ручная расстановка нот и долгих нот по сетке, темп, число тактов, звукоряд, прослушивание; уровень сохраняется в «Кастомные» с пометкой «ручной».
- **4, 6 или 7 дорожек** (настройки): D F J K, S D F J K L или как раньше; ноты сводятся к нужному числу дорожек.
- **Безопасность оболочки Android**: отключён доступ WebView к файлам и контенту, запрещён обычный HTTP, отключён `allowBackup`; установка APK из игры разрешена только с адресов автора на GitHub.

## Новое в 1.9.0

- **Пять уровней сложности**: Лайт, Начальный, Средний, Сложный, Виртуоз. «Лайт» и «Средний» строятся из «Начального» и «Сложного» прямо в игре (`deriveMode` в `js/game.js`).
- **Звук рояля**: долгий спад (как с педалью), второй расстроенный «унисон», стерео по высоте, зал длиннее.
- **+227 пьес** из piano-midi.de (CC BY-SA 3.0 DE; список в разделе «Ноты и лицензии»), всего 547.
- **Папки у композиторов**: сонаты и сборники лежат в папке, внутри все части и «Играть целиком».

## Новое в 1.8.2

- **Два пальца**: новая модель рук — у каждого пальца своя дорожка, учитывается время перемещения и удержание долгих нот. По умолчанию два пальца на всех уровнях (можно вернуть три пальца в настройках).
- **«Только эта часть / Всё произведение»** на экране скорости: для сонат и сонатин, у которых есть несколько частей, можно сыграть всё подряд (склейки делает `tools/build_groups.py`).
- **Новые пьесы** (ноты piano-midi.de, CC BY-SA 3.0 DE): Лунная соната III, Аппассионата III, Шопен (этюд op. 25 № 11, Героический полонез, Скерцо № 2, Большой блестящий вальс), Лист (Грёзы любви, Мазепа, Кампанелла, Венгерская рапсодия № 2), Дебюсси (Паспье, Менуэт, Прелюдия), Брамс (Соната № 1, Венгерский танец № 5), Чайковский (Декабрь), Шуберт (Соната D. 960 III, Фантазия «Скиталец» целиком).

## Новое в 1.8.1

- **Прослушивание**: у каждой композиции кнопка ▶ (в списке и на экране выбора скорости) — играет короткий отрывок, пока не начал игру.

## Новое в 1.8.0

- **Перспектива**: все дорожки сходятся в одну точку в самом верху экрана — клавиши вылетают из неё маленькими и растут по пути вниз (раньше появлялись «из воздуха»).
- **Фейд клавиш** (Настройки): «В середине» — клавиши видны только на середине пути; «В начале» — только вверху, до середины.
- **Звуки**: орган и 10 синтезаторных (электропиано, колокольчики, лид, 8-бит, пэд, струнные, медные, щипок, маримба, хор); все звуки стали ярче и выразительнее (подъём верхов, шире динамика, больше «зала»).
- **Android**: во время игры системные полоски скрыты, жесты у краёв экрана отключены (нужен новый APK, оболочка 1.8.0).

## Новое в 1.7.0

- **Аккаунт** (Настройки → «Аккаунт»): тот же аккаунт, что на остальных моих сайтах. Рекорды и звёзды сами сохраняются в облаке и переходят между телефоном и компьютером (сливаются по лучшему результату, ничего не теряется). Импортированные уровни и настройки устройства остаются на устройстве.
- Обновление приходит в приложения само (update.json), новый APK не нужен.

## Новое в 1.6.0

- **299 произведений** (было 28): 271 новое из Mutopia Project, 36 композиторов.
- **Обложки композиторов** в стиле игры — квадратные карточки; нажмите на обложку, чтобы открыть произведения композитора. Портреты — чёрно-белые.
- **Сложность цифрами, как в Pianista**: «Простой» 1–4, «Сложный» 5–8, «Виртуоз» 9–10 и **СУПЕР** для самых трудных уровней. Пороги считаются по всему каталогу (`songs/bounds.json`).
- **Звёзды**: у каждого произведения и сложности до 5 звёзд — за 20, 40, 60, 80 и 95% от наибольшего возможного счёта.
- **Пальцы**: в настройках можно ограничить «Сложный» и «Виртуоз» двумя одновременными клавишами (или оставить три).
- **Перспектива**: клавиши стали трапециями между лучами дорожек — по краям они наклоняются и расширяются, как в настоящей перспективе.
- **Меню Pianista**: список произведений Pianista по композиторам. Серые — пока нет свободных нот.
- **Импорт**: MIDI (.mid, .midi), MusicXML (.musicxml, .xml), сжатый MusicXML (.mxl) и ABC (.abc). Игра сама делает уровень на три сложности, он появляется во вкладке «Кастомные уровни» каталога. Свои уровни хранятся только на этом устройстве.

## Как играть
- Клавиши падают на 7 невидимых дорожек к белой полоске внизу. Нажимайте их, когда они касаются полоски.
- **Белая клавиша**: просто нажать. **Две клавиши на одной высоте**: нажать обе сразу.
- **Длинная клавиша**: нажать и держать до конца. **Мятные клавиши — глиссандо**: цепочка нот; проведите по ним пальцем не отрывая (или нажимайте по одной). На ПК — нажимайте или держите клавишу дорожки.
- Промахи не отнимают очков, они только считаются в итогах.
- Сложность: «Простой» — меньше клавиш и без сложных сочетаний; «Сложный» — все клавиши.
- Скорость ×1, ×2, ×3, ×5 (на ПК ещё ×10). Скорость меняет только полёт клавиш, музыка играет как обычно.
- На ПК клавиши по умолчанию S D F Пробел J K L. Их можно поменять в настройках. Там же тема «Windows 11».

## Произведения (общественное достояние)
Музыку исполняет встроенное пианино по нотам (MIDI) из Mutopia Project. Записей чужих исполнений в игре нет.
- Бетховен — «К Элизе»
- Моцарт — «Турецкий марш»
- Сати — «Гимнопедия № 1»

## Вид игры (Android)

В настройках «Вид игры»: «Ровные дорожки» (клавиши падают прямо) или «Перспектива» — как в Pianista, дорожки расходятся лучами из точки вверху, клавиши появляются вдали маленькими и растут по мере приближения к полоске. Нажимать по-прежнему на 7 дорожек у полоски. На ПК пункта нет.

## Положение экрана (Android)

В настройках «Положение экрана»: «Вертикально» (как в Pianista) или «Горизонтально» — те же 7 дорожек, только шире. Поворачивает экран само приложение (нужна версия APK 1.3.0 и новее). На ПК пункта нет.

## Сложности

- **Простой** — только мелодия, без аккордов, трудные ритмы превращены в долгие клавиши.
- **Сложный** — мелодия и постепенно вступающая вторая рука.
- **Виртуоз** — почти все ноты произведения (в среднем около 90%): каждый звук — клавиша, аккорды — двойные и тройные клавиши, пассажи — глиссандо.

## Как добавить мелодию
```
python3 tools/add_song.py путь/к/файлу.mid --title "Название" --composer "Композитор"
```
Скрипт сам:
- копирует MIDI в `midi/`;
- делает простую и сложную раскладку клавиш (`songs/<id>.json`);
- обновляет список произведений;
- поднимает версию и пересчитывает `update.json`.

После отправки в GitHub приложения на телефоне и ПК сами скачают новую мелодию. Переустанавливать их не нужно.

Если мелодия получилась не та:
- `--melody N` и `--bass N` — номера дорожек MIDI для мелодии и баса;
- `--split 67` — отделить аккомпанемент, если он записан на той же дорожке, что и мелодия;
- `--factor 1.2` — растянуть время, если исходный MIDI слишком быстрый.

## Обновление через облако
- Сайт игры — GitHub Pages этого репозитория. В файле `update.json` перечислены все файлы игры с SHA-256.
- Приложения при запуске проверяют `update.json`, скачивают только изменившиеся файлы и сразу применяют новую версию (если открыто меню или нажата кнопка «Проверить обновления»).
- Если новая версия трижды подряд не запустилась, приложение вернётся к встроенной.
- Новый APK (с 1.5.0): игра сама читает `https://drakkkkon.github.io/maymani/updates/allegro.json` (versionCode, url, sha256), скачивает APK, сверяет SHA-256 и открывает установщик Android. Первый раз Android попросит разрешить «Аллегро» устанавливать приложения.
- Новая оболочка для ПК (с 1.5.0): в `update.json` поле `shell` — SHA-256 файлов `pc/main.js`, `pc/preload.js`, `pc/package.json`, поле `pcShell` — их версия. Программа скачивает эти файлы, кладёт на место и перезапускается сама. `pcZip` — полный архив для старых версий.
- Старые APK (до 1.4.0) и программа для ПК 1.2.0 получат новую игру из облака, а новый APK/архив скачается через браузер — его нужно поставить один раз вручную.

## Сборка
- Android: `android/build.sh`. Нужны JDK и Android SDK (build-tools 35, android-35). Ключ подписи `allegro.jks` в репозитории не хранится.
- Windows: `pc/build.sh` (Electron 33, портативная папка) и `pc/seticon.mjs` (иконка exe).
- Раскладки клавиш: `tools/build_songs.py` (Python 3 + mido).

Шрифт Manrope — SIL Open Font License (`fonts/OFL.txt`).

## Звук рояля

Режим «Концертный рояль» использует записи **Salamander Grand Piano v3** (Alexander Holm, лицензия CC-BY 3.0, сборка sfzinstruments). Взяты три силы удара (слои v5, v10, v15 — пиано, меццо, форте) через малую терцию — 90 файлов OGG в `sounds/piano/` (`<нота>_<слой>.ogg`). Громкость нот задаёт генератор: мелодия громче, аккомпанемент мягче, фразы нарастают и стихают; по громкости выбирается слой.

## Ноты и лицензии

Ноты взяты из [Mutopia Project](https://www.mutopiaproject.org/) (MIDI набраны волонтёрами). Сами произведения — общественное достояние; лицензии наборов указаны ниже. Наборы с CC-BY / CC-BY-SA требуют указания автора набора.

- **К Элизе** — Людвиг ван Бетховен. Набор: Mutopia Project, Beethoven WoO 59, Public Domain. Лицензия: Public Domain.
- **Турецкий марш** — Вольфганг Амадей Моцарт. Набор: Mutopia Project, Mozart KV 331, Public Domain. Лицензия: Public Domain.
- **Гимнопедия № 1** — Эрик Сати. Набор: Mutopia Project, Satie Gymnopédie 1, Public Domain. Лицензия: Public Domain.
- **Ноктюрн ми-бемоль мажор, op. 9 № 2** — Фредерик Шопен. Набор: Mutopia Project, ChopinFF/O9/chopin_nocturne_op9_n2, набор: Renato Biolcati Rinaldi. Лицензия: Creative Commons Attribution-ShareAlike 3.0.
- **Минутный вальс** — Фредерик Шопен. Набор: Mutopia Project, ChopinFF/O64/chopin_valse_op64_no1, набор: Magnus Lewis-Smith. Лицензия: Public Domain.
- **Фантазия-экспромт** — Фредерик Шопен. Набор: Mutopia Project, ChopinFF/O66/chopin_fantaisie-impromptu, набор: Guy D. Lederfein. Лицензия: Public Domain.
- **Марш деревянных солдатиков** — Пётр Чайковский. Набор: Mutopia Project, TchaikovskyPI/O39/05MarchOfTheWoodenSoldiers, набор: Anonymous. Лицензия: Public Domain.
- **Старинная французская песенка** — Пётр Чайковский. Набор: Mutopia Project, TchaikovskyPI/O39/16OldFrenchSong, набор: David McNamara. Лицензия: Public Domain.
- **Арабеска № 1** — Клод Дебюсси. Набор: Mutopia Project, DebussyC/L66/debussy_Arabesque_1, набор: Keith OHara. Лицензия: Public Domain.
- **Лунный свет** — Клод Дебюсси. Набор: Mutopia Project, DebussyC/L75/debussy_Ste_Bergamesq_Clair, набор: Keith OHara. Лицензия: Public Domain.
- **Шум прибоя (Rumores de la caleta)** — Исаак Альбенис. Набор: Mutopia Project, AlbenizIMF/O71/Rumores_de_la-caleta, набор: David Surtees. Лицензия: Public Domain.
- **Утешение № 3** — Ференц Лист. Набор: Mutopia Project, LisztF/S.172/liszt-consolation-no3, набор: Ryan Prince. Лицензия: Creative Commons Attribution 3.0.
- **Грёзы** — Роберт Шуман. Набор: Mutopia Project, SchumannR/O15/SchumannOp15No07, набор: Ying-Chun Liu. Лицензия: Public Domain.
- **Смелый наездник** — Роберт Шуман. Набор: Mutopia Project, SchumannR/O68/schumann-op68-08-cavalier-sauvage, набор: Philippe Hézaine. Лицензия: Creative Commons Attribution-ShareAlike 2.5.
- **Музыкальный момент № 3** — Франц Шуберт. Набор: Mutopia Project, SchubertF/D780/MomentsNo3, набор: Claude Chaudron. Лицензия: Public Domain.
- **Вальс ля-бемоль мажор, op. 39 № 15** — Иоганнес Брамс. Набор: Mutopia Project, BrahmsJ/O39/waltz-op39-15, набор: Brian D. Rude. Лицензия: Public Domain.
- **Арабеска** — Фридрих Бургмюллер. Набор: Mutopia Project, BurgmullerJFF/O100/25EF-02, набор: Bas Wassink. Лицензия: Public Domain.
- **Ноктюрн № 5** — Джон Филд. Набор: Mutopia Project, FieldJ/H37/Field_Nocturne_5, набор: Alex Schreiber. Лицензия: Creative Commons Attribution-ShareAlike 4.0.
- **Прелюдия до-диез минор** — Сергей Рахманинов. Набор: Mutopia Project, RachmaninoffS/O3/rach-prelude-op3-no2, набор: Petro Kostandy. Лицензия: Creative Commons Attribution-ShareAlike 4.0.
- **Этюд до-диез минор, op. 2 № 1** — Александр Скрябин. Набор: Mutopia Project, ScriabinA/O2/scriabin_etude_2_1, набор: Guy D. Lederfein. Лицензия: Public Domain.
- **В пещере горного короля** — Эдвард Григ. Набор: Mutopia Project, GriegE/O46/Dans_l_antre_du_roi_de_la_montagne, набор: Coyau. Лицензия: Public Domain.
- **Гносьенна № 1** — Эрик Сати. Набор: Mutopia Project, SatieE/Gnossienne/no_1, набор: Knute Snortum. Лицензия: Creative Commons Attribution-ShareAlike 4.0.
- **Артист эстрады (The Entertainer)** — Скотт Джоплин. Набор: Mutopia Project, JoplinS/entertainer, набор: Chris Sawer. Лицензия: Public Domain.
- **Регтайм кленового листа** — Скотт Джоплин. Набор: Mutopia Project, JoplinS/maple, набор: Chris Sawer. Лицензия: Public Domain.
- **Соната до мажор K. 545, часть I** — Вольфганг Амадей Моцарт. Набор: Mutopia Project, MozartWA/KV545/K545-1, набор: Alejandro Sierra. Лицензия: Creative Commons Attribution-ShareAlike 3.0.
- **Прелюдия до мажор, BWV 846** — Иоганн Себастьян Бах. Набор: Mutopia Project, BachJS/BWV846/wtk1-prelude1, набор: Tobias Erbsland. Лицензия: Public Domain.
- **Лунная соната, часть I** — Людвиг ван Бетховен. Набор: Mutopia Project, BeethovenLv/O27/moonlight, набор: Stewart Holmes. Лицензия: Creative Commons Attribution-ShareAlike 2.5.
- **Сакура** — Народная песня. Набор: Mutopia Project, Traditional/JPM037-Sakura-Miyotote, набор: patrick stanistreet. Лицензия: Public Domain.

### Добавлено в 1.6.0 (271 произведений)

Авторы наборов и полные условия лицензий — на странице каждого произведения в Mutopia Project.

- **Менуэт соль мажор, BWV Анх. 114** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 75](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=75) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh114/anna-magdalena-04/). Лицензия: Public Domain.
- **Менуэт соль минор, BWV Анх. 115** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 76](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=76) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh115/anna-magdalena-05/). Лицензия: Public Domain.
- **Менуэт соль мажор, BWV Анх. 116** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 77](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=77) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh116/anna-magdalena-07/). Лицензия: Public Domain.
- **Менуэт фа мажор, BWV Анх. 113** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 74](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=74) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh113/anna-magdalena-03/). Лицензия: Public Domain.
- **Менуэт си-бемоль мажор, BWV Анх. 118** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1014](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1014) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh118/BWV-118/). Лицензия: Public Domain.
- **Менуэт ля минор, BWV Анх. 120** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1612](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1612) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh120/BWV-120/). Лицензия: Public Domain.
- **Полонез соль минор, BWV Анх. 119** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1016](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1016) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh119/BWV-119/). Лицензия: Public Domain.
- **Марш ми-бемоль мажор, BWV Анх. 127** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1614](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1614) (https://www.mutopiaproject.org/ftp/BachJS/BWVAnh127/BWV-127/). Лицензия: Public Domain.
- **Инвенция № 1 до мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 40](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=40) (https://www.mutopiaproject.org/ftp/BachJS/BWV772/bach-invention-01/). Лицензия: CC BY-SA.
- **Инвенция № 2 до минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 58](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=58) (https://www.mutopiaproject.org/ftp/BachJS/BWV773/bach-invention-02/). Лицензия: Public Domain.
- **Инвенция № 3 ре мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 70](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=70) (https://www.mutopiaproject.org/ftp/BachJS/BWV774/bach-invention-03/). Лицензия: Public Domain.
- **Инвенция № 4 ре минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 67](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=67) (https://www.mutopiaproject.org/ftp/BachJS/BWV775/bach-invention-04/). Лицензия: Public Domain.
- **Инвенция № 5 ми-бемоль мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 55](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=55) (https://www.mutopiaproject.org/ftp/BachJS/BWV776/bach-invention-05/). Лицензия: Public Domain.
- **Инвенция № 6 ми мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 159](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=159) (https://www.mutopiaproject.org/ftp/BachJS/BWV777/bach-invention-06/). Лицензия: CC BY-SA.
- **Инвенция № 7 ми минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 73](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=73) (https://www.mutopiaproject.org/ftp/BachJS/BWV778/bach-invention-07/). Лицензия: Public Domain.
- **Инвенция № 8 фа мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 61](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=61) (https://www.mutopiaproject.org/ftp/BachJS/BWV779/bach-invention-08/). Лицензия: Public Domain.
- **Инвенция № 9 фа минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 171](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=171) (https://www.mutopiaproject.org/ftp/BachJS/BWV780/bach-invention-09/). Лицензия: CC BY-SA.
- **Инвенция № 10 соль мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 62](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=62) (https://www.mutopiaproject.org/ftp/BachJS/BWV781/bach-invention-10/). Лицензия: Public Domain.
- **Инвенция № 11 соль минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 71](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=71) (https://www.mutopiaproject.org/ftp/BachJS/BWV782/bach-invention-11/). Лицензия: Public Domain.
- **Инвенция № 12 ля мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 174](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=174) (https://www.mutopiaproject.org/ftp/BachJS/BWV783/bach-invention-12/). Лицензия: CC BY-SA.
- **Инвенция № 13 ля минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 59](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=59) (https://www.mutopiaproject.org/ftp/BachJS/BWV784/bach-invention-13/). Лицензия: Public Domain.
- **Инвенция № 14 си-бемоль мажор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 72](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=72) (https://www.mutopiaproject.org/ftp/BachJS/BWV785/bach-invention-14/). Лицензия: Public Domain.
- **Инвенция № 15 си минор** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 68](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=68) (https://www.mutopiaproject.org/ftp/BachJS/BWV786/bach-invention-15/). Лицензия: Public Domain.
- **Симфония (трёхголосная инвенция) № 1** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 142](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=142) (https://www.mutopiaproject.org/ftp/BachJS/BWV787/bwv787/). Лицензия: Public Domain.
- **Прелюдия до минор, ХТК I, BWV 847** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 550](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=550) (https://www.mutopiaproject.org/ftp/BachJS/BWV847/bwv847a/). Лицензия: Public Domain.
- **Фуга до минор, ХТК I, BWV 847** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1941](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1941) (https://www.mutopiaproject.org/ftp/BachJS/BWV847/fuga2/). Лицензия: CC BY-SA.
- **Фуга до мажор, ХТК I, BWV 846** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 4](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=4) (https://www.mutopiaproject.org/ftp/BachJS/BWV846/wtk1-fugue1/). Лицензия: Public Domain.
- **Прелюдия ре минор, ХТК I, BWV 851** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 538](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=538) (https://www.mutopiaproject.org/ftp/BachJS/BWV851/bwv851a/). Лицензия: Public Domain.
- **Маленькая прелюдия ре минор, BWV 926** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 69](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=69) (https://www.mutopiaproject.org/ftp/BachJS/BWV926/bach-praeludium-02/). Лицензия: Public Domain.
- **Итальянский концерт, часть I** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1826](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1826) (https://www.mutopiaproject.org/ftp/BachJS/BWV971/piano/). Лицензия: CC BY-SA.
- **Французская сюита № 5: Гавот** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 99](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=99) (https://www.mutopiaproject.org/ftp/BachJS/BWV816/french-suite-5/). Лицензия: Public Domain.
- **Французская сюита № 5: Бурре** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 99](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=99) (https://www.mutopiaproject.org/ftp/BachJS/BWV816/french-suite-5/). Лицензия: Public Domain.
- **Токката и фуга ре минор, BWV 565** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1780](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1780) (https://www.mutopiaproject.org/ftp/BachJS/BWV565/ToccataFugue/). Лицензия: Public Domain.
- **Ария из Оркестровой сюиты № 3** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 242](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=242) (https://www.mutopiaproject.org/ftp/BachJS/BWV1068/bach-air/). Лицензия: CC BY-SA.
- **Полонез фа мажор, BWV Анх. 117а** — Иоганн Себастьян Бах. Набор: [Mutopia Project № 1013](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1013) (https://www.mutopiaproject.org/ftp/BachJS/BWV117a/BWV-117a/). Лицензия: Public Domain.
- **Лунная соната, часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 276](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=276) (https://www.mutopiaproject.org/ftp/BeethovenLv/O27/moonlight/). Лицензия: CC BY-SA.
- **Патетическая соната, часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 299](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=299) (https://www.mutopiaproject.org/ftp/BeethovenLv/O13/pathetique-1/). Лицензия: Public Domain.
- **Патетическая соната, часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 295](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=295) (https://www.mutopiaproject.org/ftp/BeethovenLv/O13/pathetique-2/). Лицензия: Public Domain.
- **Патетическая соната, часть III (Рондо)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 296](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=296) (https://www.mutopiaproject.org/ftp/BeethovenLv/O13/pathetique-3/). Лицензия: Public Domain.
- **Соната № 19, часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 912](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=912) (https://www.mutopiaproject.org/ftp/BeethovenLv/O49/LVB_Sonate_49no1_1/). Лицензия: Public Domain.
- **Соната № 19, часть II (Рондо)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 913](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=913) (https://www.mutopiaproject.org/ftp/BeethovenLv/O49/LVB_Sonate_49no1_2/). Лицензия: Public Domain.
- **Соната № 20, часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 776](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=776) (https://www.mutopiaproject.org/ftp/BeethovenLv/O49/LVB_Sonate_49no2_1/). Лицензия: Public Domain.
- **Соната № 20, часть II (Менуэт)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 777](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=777) (https://www.mutopiaproject.org/ftp/BeethovenLv/O49/LVB_Sonate_49no2_2/). Лицензия: Public Domain.
- **Соната № 25 «Кукушка», часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 955](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=955) (https://www.mutopiaproject.org/ftp/BeethovenLv/O79/LVB_Sonate_79_1/). Лицензия: Public Domain.
- **Соната № 25, часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 956](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=956) (https://www.mutopiaproject.org/ftp/BeethovenLv/O79/LVB_Sonate_79_2/). Лицензия: Public Domain.
- **Соната № 25, часть III** — Людвиг ван Бетховен. Набор: [Mutopia Project № 957](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=957) (https://www.mutopiaproject.org/ftp/BeethovenLv/O79/LVB_Sonate_79_3/). Лицензия: Public Domain.
- **Соната № 1, часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1211](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1211) (https://www.mutopiaproject.org/ftp/BeethovenLv/O2/LVB_Sonate_02no1_1/). Лицензия: Public Domain.
- **Соната № 1, часть II (Адажио)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 2070](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2070) (https://www.mutopiaproject.org/ftp/BeethovenLv/O2/LVB_Sonate_02no1_2/). Лицензия: CC BY-SA.
- **Соната № 1, часть III (Менуэт)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1276](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1276) (https://www.mutopiaproject.org/ftp/BeethovenLv/O2/LVB_Sonate_02no1_3/). Лицензия: Public Domain.
- **Соната № 1, часть IV (Престиссимо)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1277](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1277) (https://www.mutopiaproject.org/ftp/BeethovenLv/O2/LVB_Sonate_02no1_4/). Лицензия: Public Domain.
- **Соната № 6, часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 992](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=992) (https://www.mutopiaproject.org/ftp/BeethovenLv/O10/lvb_sonate_10no2_1/). Лицензия: Public Domain.
- **Соната № 6, часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 993](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=993) (https://www.mutopiaproject.org/ftp/BeethovenLv/O10/lvb_sonate_10no2_2/). Лицензия: Public Domain.
- **Соната № 6, часть III (Престо)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 994](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=994) (https://www.mutopiaproject.org/ftp/BeethovenLv/O10/lvb_sonate_10no2_3/). Лицензия: Public Domain.
- **Соната № 5, часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 778](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=778) (https://www.mutopiaproject.org/ftp/BeethovenLv/O10/LVB_Sonate_10no1_1/). Лицензия: Public Domain.
- **Соната № 5, часть III (Престиссимо)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 779](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=779) (https://www.mutopiaproject.org/ftp/BeethovenLv/O10/LVB_Sonate_10no1_3/). Лицензия: Public Domain.
- **Соната № 24 «Тереза», часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1137](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1137) (https://www.mutopiaproject.org/ftp/BeethovenLv/O78/LVB_Sonate_78_1/). Лицензия: Public Domain.
- **Соната № 24, часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1161](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1161) (https://www.mutopiaproject.org/ftp/BeethovenLv/O78/LVB_Sonate_78_2/). Лицензия: Public Domain.
- **Соната № 17 «Буря», часть I** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1509](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1509) (https://www.mutopiaproject.org/ftp/BeethovenLv/O31/LVB_Sonate_31no2_1/). Лицензия: Public Domain.
- **Соната № 17 «Буря», часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 1510](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1510) (https://www.mutopiaproject.org/ftp/BeethovenLv/O31/LVB_Sonate_31no2_2/). Лицензия: Public Domain.
- **Аппассионата, часть II** — Людвиг ван Бетховен. Набор: [Mutopia Project № 288](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=288) (https://www.mutopiaproject.org/ftp/BeethovenLv/O57/LVB_Sonate_57_2/). Лицензия: Public Domain.
- **Менуэт ми-бемоль мажор, WoO 82** — Людвиг ван Бетховен. Набор: [Mutopia Project № 904](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=904) (https://www.mutopiaproject.org/ftp/BeethovenLv/WoO82/menuett_WoO82/). Лицензия: Public Domain.
- **Ярость по поводу утерянного гроша (Рондо-каприччио)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 498](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=498) (https://www.mutopiaproject.org/ftp/BeethovenLv/O129/beethoven_rondo_op129/). Лицензия: Public Domain.
- **Симфония № 5 (переложение для фортепиано)** — Людвиг ван Бетховен. Набор: [Mutopia Project № 497](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=497) (https://www.mutopiaproject.org/ftp/BeethovenLv/O67/beethoven_fifth_op67/). Лицензия: Public Domain.
- **Прелюдия фа минор, WoO 55** — Людвиг ван Бетховен. Набор: [Mutopia Project № 939](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=939) (https://www.mutopiaproject.org/ftp/BeethovenLv/WoO55/prelude_WoO55/). Лицензия: Public Domain.
- **Соната до мажор K. 545, часть II** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 1007](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1007) (https://www.mutopiaproject.org/ftp/MozartWA/KV545/K545-2/). Лицензия: CC BY-SA.
- **Соната до мажор K. 545, часть III** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 1027](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1027) (https://www.mutopiaproject.org/ftp/MozartWA/KV545/K545-3/). Лицензия: CC BY-SA.
- **Соната K. 331: Тема с вариациями** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 614](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=614) (https://www.mutopiaproject.org/ftp/MozartWA/KV331/KV331_1_1_tema/). Лицензия: Public Domain.
- **Соната K. 331: Вариация 1** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 615](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=615) (https://www.mutopiaproject.org/ftp/MozartWA/KV331/KV331_1_2_var1/). Лицензия: Public Domain.
- **Соната K. 331: Вариация 2** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 616](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=616) (https://www.mutopiaproject.org/ftp/MozartWA/KV331/KV331_1_3_var2/). Лицензия: Public Domain.
- **Соната K. 331: Вариация 3** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 617](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=617) (https://www.mutopiaproject.org/ftp/MozartWA/KV331/KV331_1_4_var3/). Лицензия: Public Domain.
- **Соната K. 331: Вариация 4** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 618](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=618) (https://www.mutopiaproject.org/ftp/MozartWA/KV331/KV331_1_5_var4/). Лицензия: Public Domain.
- **Соната K. 331: Вариация 6** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 620](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=620) (https://www.mutopiaproject.org/ftp/MozartWA/KV331/KV331_1_7_var6/). Лицензия: Public Domain.
- **Фантазия ре минор, K. 397** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 2034](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2034) (https://www.mutopiaproject.org/ftp/MozartWA/KV397/Fantasia/). Лицензия: Public Domain.
- **Соната до минор K. 457, часть I** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 356](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=356) (https://www.mutopiaproject.org/ftp/MozartWA/KV457/sonata1/). Лицензия: Public Domain.
- **Соната до мажор K. 309, часть I** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 1379](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1379) (https://www.mutopiaproject.org/ftp/MozartWA/KV309/KV309_1/). Лицензия: Public Domain.
- **Жига соль мажор, K. 574** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 239](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=239) (https://www.mutopiaproject.org/ftp/MozartWA/KV574/k574/). Лицензия: Public Domain.
- **Траурный марш, K. 453a** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 446](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=446) (https://www.mutopiaproject.org/ftp/MozartWA/KV453a/k453a/). Лицензия: Public Domain.
- **Маленькая ночная серенада, часть I** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 2230](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2230) (https://www.mutopiaproject.org/ftp/MozartWA/KV525/MozartWA-KV525/). Лицензия: Public Domain.
- **Маленькая ночная серенада, часть IV** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 2230](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2230) (https://www.mutopiaproject.org/ftp/MozartWA/KV525/MozartWA-KV525/). Лицензия: Public Domain.
- **Симфония № 25, часть I** — Вольфганг Амадей Моцарт. Набор: [Mutopia Project № 1380](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1380) (https://www.mutopiaproject.org/ftp/MozartWA/KV183/Symphony25_1/). Лицензия: Public Domain.
- **Ноктюрн си-бемоль минор, op. 9 № 1** — Фредерик Шопен. Набор: [Mutopia Project № 582](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=582) (https://www.mutopiaproject.org/ftp/ChopinFF/O9/nocturne_in_b-flat_minor/). Лицензия: CC BY-SA.
- **Ноктюрн си мажор, op. 9 № 3** — Фредерик Шопен. Набор: [Mutopia Project № 1955](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1955) (https://www.mutopiaproject.org/ftp/ChopinFF/O9/chopin_nocturne_op9_n3/). Лицензия: CC BY-SA.
- **Ноктюрн ре-бемоль мажор, op. 27 № 2** — Фредерик Шопен. Набор: [Mutopia Project № 486](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=486) (https://www.mutopiaproject.org/ftp/ChopinFF/O27/chopin-nocturne-8/). Лицензия: CC BY-SA.
- **Ноктюрн ми минор, op. 72 № 1** — Фредерик Шопен. Набор: [Mutopia Project № 509](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=509) (https://www.mutopiaproject.org/ftp/ChopinFF/O72/nocturne_in_e_minor/). Лицензия: CC BY-SA.
- **Вальс си минор, op. 69 № 2** — Фредерик Шопен. Набор: [Mutopia Project № 511](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=511) (https://www.mutopiaproject.org/ftp/ChopinFF/O69/w10-h-moll-cfi/). Лицензия: Public Domain.
- **Прелюдия ля минор, op. 28 № 2** — Фредерик Шопен. Набор: [Mutopia Project № 494](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=494) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-2/). Лицензия: CC BY-SA.
- **Прелюдия соль мажор, op. 28 № 3** — Фредерик Шопен. Набор: [Mutopia Project № 2159](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2159) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-3/). Лицензия: CC BY-SA.
- **Прелюдия ми минор, op. 28 № 4** — Фредерик Шопен. Набор: [Mutopia Project № 468](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=468) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-4/). Лицензия: Public Domain.
- **Прелюдия си минор, op. 28 № 6** — Фредерик Шопен. Набор: [Mutopia Project № 469](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=469) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-6/). Лицензия: Public Domain.
- **Прелюдия фа-диез минор, op. 28 № 8** — Фредерик Шопен. Набор: [Mutopia Project № 2166](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2166) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-8/). Лицензия: CC BY-SA.
- **Прелюдия ми мажор, op. 28 № 9** — Фредерик Шопен. Набор: [Mutopia Project № 2168](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2168) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-9/). Лицензия: CC BY-SA.
- **Прелюдия соль-диез минор, op. 28 № 12** — Фредерик Шопен. Набор: [Mutopia Project № 2173](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2173) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-12/). Лицензия: CC BY-SA.
- **Прелюдия фа-диез мажор, op. 28 № 13** — Фредерик Шопен. Набор: [Mutopia Project № 2174](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2174) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-13/). Лицензия: CC BY-SA.
- **Прелюдия «Капли дождя», op. 28 № 15** — Фредерик Шопен. Набор: [Mutopia Project № 471](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=471) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-15/). Лицензия: Public Domain.
- **Прелюдия си-бемоль минор, op. 28 № 16** — Фредерик Шопен. Набор: [Mutopia Project № 2176](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2176) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-16/). Лицензия: CC BY-SA.
- **Прелюдия фа минор, op. 28 № 18** — Фредерик Шопен. Набор: [Mutopia Project № 2191](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2191) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-18/). Лицензия: CC BY-SA.
- **Прелюдия ми-бемоль мажор, op. 28 № 19** — Фредерик Шопен. Набор: [Mutopia Project № 2192](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2192) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-19/). Лицензия: CC BY-SA.
- **Прелюдия до минор, op. 28 № 20** — Фредерик Шопен. Набор: [Mutopia Project № 472](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=472) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-20/). Лицензия: Public Domain.
- **Прелюдия соль минор, op. 28 № 22** — Фредерик Шопен. Набор: [Mutopia Project № 2214](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2214) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-22/). Лицензия: CC BY-SA.
- **Прелюдия фа мажор, op. 28 № 23** — Фредерик Шопен. Набор: [Mutopia Project № 2220](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2220) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-23/). Лицензия: CC BY-SA.
- **Прелюдия ре минор, op. 28 № 24** — Фредерик Шопен. Набор: [Mutopia Project № 2221](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2221) (https://www.mutopiaproject.org/ftp/ChopinFF/O28/Chop-28-24/). Лицензия: CC BY-SA.
- **Прелюдия до-диез минор, op. 45** — Фредерик Шопен. Набор: [Mutopia Project № 1776](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1776) (https://www.mutopiaproject.org/ftp/ChopinFF/O45/chopin_prelude_op45/). Лицензия: Public Domain.
- **Этюд до мажор, op. 10 № 1** — Фредерик Шопен. Набор: [Mutopia Project № 914](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=914) (https://www.mutopiaproject.org/ftp/ChopinFF/O10/chp-10-01/). Лицензия: Public Domain.
- **Этюд ля минор, op. 10 № 2** — Фредерик Шопен. Набор: [Mutopia Project № 508](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=508) (https://www.mutopiaproject.org/ftp/ChopinFF/O10/10-02-i/). Лицензия: Public Domain.
- **Этюд «На чёрных клавишах», op. 10 № 5** — Фредерик Шопен. Набор: [Mutopia Project № 926](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=926) (https://www.mutopiaproject.org/ftp/ChopinFF/O10/chp-10-05/). Лицензия: Public Domain.
- **Этюд фа минор, op. 10 № 9** — Фредерик Шопен. Набор: [Mutopia Project № 484](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=484) (https://www.mutopiaproject.org/ftp/ChopinFF/O10/chopin-op-10-09-wfi/). Лицензия: Public Domain.
- **Революционный этюд, op. 10 № 12** — Фредерик Шопен. Набор: [Mutopia Project № 743](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=743) (https://www.mutopiaproject.org/ftp/ChopinFF/O10/op-10-12-wfi/). Лицензия: Public Domain.
- **Этюд «Эолова арфа», op. 25 № 1** — Фредерик Шопен. Набор: [Mutopia Project № 489](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=489) (https://www.mutopiaproject.org/ftp/ChopinFF/O25/chopin-op-25-01/). Лицензия: Public Domain.
- **Этюд фа минор, op. 25 № 2** — Фредерик Шопен. Набор: [Mutopia Project № 757](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=757) (https://www.mutopiaproject.org/ftp/ChopinFF/O25/PS-chopin-25-02/). Лицензия: Public Domain.
- **Мазурка соль-диез минор, op. 33 № 1** — Фредерик Шопен. Набор: [Mutopia Project № 1682](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1682) (https://www.mutopiaproject.org/ftp/ChopinFF/O33/Mazurka-Op33-No1/). Лицензия: CC BY.
- **Мазурка фа-диез минор, op. 6 № 1** — Фредерик Шопен. Набор: [Mutopia Project № 1687](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1687) (https://www.mutopiaproject.org/ftp/ChopinFF/O6/Mazurka-Op6-No1/). Лицензия: CC BY.
- **Соната № 2, финал** — Фредерик Шопен. Набор: [Mutopia Project № 1727](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1727) (https://www.mutopiaproject.org/ftp/ChopinFF/O35/chp-op-35-4-scholz-fi/). Лицензия: Public Domain.
- **Новый этюд фа минор** — Фредерик Шопен. Набор: [Mutopia Project № 1895](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1895) (https://www.mutopiaproject.org/ftp/ChopinFF/B130/TroisNouvellesEtudes_Chopin_n1/). Лицензия: Public Domain.
- **Детские сцены: О чужих странах и людях** — Роберт Шуман. Набор: [Mutopia Project № 354](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=354) (https://www.mutopiaproject.org/ftp/SchumannR/O15/SchumannOp15No01/). Лицензия: Public Domain.
- **Детские сцены: Курьёзная история** — Роберт Шуман. Набор: [Mutopia Project № 355](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=355) (https://www.mutopiaproject.org/ftp/SchumannR/O15/SchumannOp15No02/). Лицензия: CC BY.
- **Детские сцены: Важное событие** — Роберт Шуман. Набор: [Mutopia Project № 374](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=374) (https://www.mutopiaproject.org/ftp/SchumannR/O15/SchumannOp15No06/). Лицензия: CC BY.
- **Альбом для юношества: Мелодия** — Роберт Шуман. Набор: [Mutopia Project № 647](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=647) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-01-melodie/). Лицензия: CC BY-SA.
- **Альбом для юношества: Солдатский марш** — Роберт Шуман. Набор: [Mutopia Project № 650](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=650) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-02-marche-militaire/). Лицензия: CC BY-SA.
- **Альбом для юношества: Песенка** — Роберт Шуман. Набор: [Mutopia Project № 651](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=651) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-03-chanson-fredonnee/). Лицензия: CC BY-SA.
- **Альбом для юношества: Хорал** — Роберт Шуман. Набор: [Mutopia Project № 782](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=782) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-04-choral/). Лицензия: CC BY-SA.
- **Альбом для юношества: Пьеска** — Роберт Шуман. Набор: [Mutopia Project № 653](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=653) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-05-petite-piece/). Лицензия: CC BY-SA.
- **Альбом для юношества: Бедная сиротка** — Роберт Шуман. Набор: [Mutopia Project № 687](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=687) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-06-pauvre-orpheline/). Лицензия: CC BY-SA.
- **Альбом для юношества: Охотничья песенка** — Роберт Шуман. Набор: [Mutopia Project № 691](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=691) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-07-chanson-du-chasseur/). Лицензия: CC BY-SA.
- **Альбом для юношества: Народная песенка** — Роберт Шуман. Набор: [Mutopia Project № 675](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=675) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-09-chanson-populaire/). Лицензия: CC BY-SA.
- **Альбом для юношества: Весёлый крестьянин** — Роберт Шуман. Набор: [Mutopia Project № 659](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=659) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-10-gai-laboureur/). Лицензия: CC BY-SA.
- **Альбом для юношества: Сицилийская песенка** — Роберт Шуман. Набор: [Mutopia Project № 783](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=783) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-11-sicilienne/). Лицензия: CC BY-SA.
- **Альбом для юношества: Дед Мороз** — Роберт Шуман. Набор: [Mutopia Project № 784](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=784) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-12-Pere-Fouettard/). Лицензия: CC BY-SA.
- **Альбом для юношества: Май, милый май** — Роберт Шуман. Набор: [Mutopia Project № 662](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=662) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-13-Mai-cher-Mai/). Лицензия: CC BY-SA.
- **Альбом для юношества: Маленький этюд** — Роберт Шуман. Набор: [Mutopia Project № 786](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=786) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-14-petite-etude/). Лицензия: CC BY-SA.
- **Альбом для юношества: Первая утрата** — Роберт Шуман. Набор: [Mutopia Project № 676](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=676) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-16-premier-chagrin/). Лицензия: CC BY-SA.
- **Альбом для юношества: Песня жнецов** — Роберт Шуман. Набор: [Mutopia Project № 663](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=663) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-18-moissonneurs/). Лицензия: CC BY-SA.
- **Альбом для юношества: Песня итальянских моряков** — Роберт Шуман. Набор: [Mutopia Project № 688](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=688) (https://www.mutopiaproject.org/ftp/SchumannR/O68/schumann-op68-36-chant-de-marins-italiens/). Лицензия: CC BY-SA.
- **Романс фа-диез мажор, op. 28 № 2** — Роберт Шуман. Набор: [Mutopia Project № 314](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=314) (https://www.mutopiaproject.org/ftp/SchumannR/O28/romanze-op28-2/). Лицензия: Public Domain.
- **Экспромт ми-бемоль мажор, op. 90 № 2** — Франц Шуберт. Набор: [Mutopia Project № 1551](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1551) (https://www.mutopiaproject.org/ftp/SchubertF/D899/SchubertF-D899-2-Impromptu/). Лицензия: Public Domain.
- **Экспромт соль-бемоль мажор, op. 90 № 3** — Франц Шуберт. Набор: [Mutopia Project № 1193](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1193) (https://www.mutopiaproject.org/ftp/SchubertF/D899/SchubertF-D899-3-Impromptu/). Лицензия: Public Domain.
- **Экспромт до минор, op. 90 № 1** — Франц Шуберт. Набор: [Mutopia Project № 1192](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1192) (https://www.mutopiaproject.org/ftp/SchubertF/D899/SchubertF-D899-1-Impromptu/). Лицензия: Public Domain.
- **Экспромт ля-бемоль мажор, op. 90 № 4** — Франц Шуберт. Набор: [Mutopia Project № 1552](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1552) (https://www.mutopiaproject.org/ftp/SchubertF/D899/SchubertF-D899-4-Impromptu/). Лицензия: Public Domain.
- **Венгерская мелодия, D. 817** — Франц Шуберт. Набор: [Mutopia Project № 758](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=758) (https://www.mutopiaproject.org/ftp/SchubertF/D817/Ungarische/). Лицензия: Public Domain.
- **Военный марш № 1** — Франц Шуберт. Набор: [Mutopia Project № 1545](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1545) (https://www.mutopiaproject.org/ftp/SchubertF/D733/SchubertF-D733-1-TroisMarches/). Лицензия: Public Domain.
- **Лесной царь** — Франц Шуберт. Набор: [Mutopia Project № 1030](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1030) (https://www.mutopiaproject.org/ftp/SchubertF/D328/Erlkoenig/). Лицензия: Public Domain.
- **Интермеццо ля мажор, op. 118 № 2** — Иоганнес Брамс. Набор: [Mutopia Project № 535](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=535) (https://www.mutopiaproject.org/ftp/BrahmsJ/O118/intermezzo/). Лицензия: Public Domain.
- **Вальс № 10, op. 39** — Иоганнес Брамс. Набор: [Mutopia Project № 2164](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2164) (https://www.mutopiaproject.org/ftp/BrahmsJ/O39/waltz-op39-10/). Лицензия: Public Domain.
- **Утешение № 1** — Ференц Лист. Набор: [Mutopia Project № 1654](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1654) (https://www.mutopiaproject.org/ftp/LisztF/S.172/liszt-consolation-no1/). Лицензия: CC BY.
- **Утешение № 4** — Ференц Лист. Набор: [Mutopia Project № 1650](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1650) (https://www.mutopiaproject.org/ftp/LisztF/S.172/liszt-consolation-no4/). Лицензия: CC BY.
- **Времена года: Январь. У камелька** — Пётр Чайковский. Набор: [Mutopia Project № 1171](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1171) (https://www.mutopiaproject.org/ftp/TchaikovskyPI/O37/Tschaikowsky-op37.1/). Лицензия: Public Domain.
- **Времена года: Февраль. Масленица** — Пётр Чайковский. Набор: [Mutopia Project № 1398](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1398) (https://www.mutopiaproject.org/ftp/TchaikovskyPI/O37/Tschaikowsky-op37.2/). Лицензия: Public Domain.
- **Времена года: Август. Жатва** — Пётр Чайковский. Набор: [Mutopia Project № 803](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=803) (https://www.mutopiaproject.org/ftp/TchaikovskyPI/O37/Tschaikowsky-op37.8/). Лицензия: Public Domain.
- **Утренняя молитва** — Пётр Чайковский. Набор: [Mutopia Project № 2032](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2032) (https://www.mutopiaproject.org/ftp/TchaikovskyPI/O39/01MorningPrayer/). Лицензия: Public Domain.
- **Неаполитанский танец из «Лебединого озера»** — Пётр Чайковский. Набор: [Mutopia Project № 896](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=896) (https://www.mutopiaproject.org/ftp/TchaikovskyPI/dansenapolitaine/). Лицензия: Public Domain.
- **Прелюдия фа-диез минор, op. 23 № 1** — Сергей Рахманинов. Набор: [Mutopia Project № 1958](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1958) (https://www.mutopiaproject.org/ftp/RachmaninoffS/O23/rach-prelude23-01/). Лицензия: CC BY-SA.
- **Прелюдия си-бемоль мажор, op. 23 № 2** — Сергей Рахманинов. Набор: [Mutopia Project № 1960](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1960) (https://www.mutopiaproject.org/ftp/RachmaninoffS/O23/rach-prelude23-02/). Лицензия: CC BY-SA.
- **Прелюдия ре мажор, op. 23 № 4** — Сергей Рахманинов. Набор: [Mutopia Project № 1993](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1993) (https://www.mutopiaproject.org/ftp/RachmaninoffS/O23/rach-prelude23-04/). Лицензия: CC BY-SA.
- **Прелюдия соль минор, op. 23 № 5** — Сергей Рахманинов. Набор: [Mutopia Project № 2001](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2001) (https://www.mutopiaproject.org/ftp/RachmaninoffS/O23/rach-prelude23-05/). Лицензия: CC BY-SA.
- **Прелюдия ми-бемоль мажор, op. 23 № 6** — Сергей Рахманинов. Набор: [Mutopia Project № 1996](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1996) (https://www.mutopiaproject.org/ftp/RachmaninoffS/O23/rach-prelude23-06/). Лицензия: CC BY-SA.
- **Прелюдия соль-бемоль мажор, op. 23 № 10** — Сергей Рахманинов. Набор: [Mutopia Project № 2058](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2058) (https://www.mutopiaproject.org/ftp/RachmaninoffS/O23/rach-prelude23-10/). Лицензия: CC BY-SA.
- **Прелюдия, op. 11** — Александр Скрябин. Набор: [Mutopia Project № 1779](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1779) (https://www.mutopiaproject.org/ftp/ScriabinA/O11/Scriabin_prelude_op11no1/). Лицензия: Public Domain.
- **Прелюдия, op. 59 № 2** — Александр Скрябин. Набор: [Mutopia Project № 445](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=445) (https://www.mutopiaproject.org/ftp/ScriabinA/O59/prelude/). Лицензия: Public Domain.
- **Прелюдия, op. 16 № 1** — Александр Скрябин. Набор: [Mutopia Project № 759](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=759) (https://www.mutopiaproject.org/ftp/ScriabinA/O16/scriabine-op16-no1/). Лицензия: CC BY-SA.
- **Прелюдия, op. 16 № 2** — Александр Скрябин. Набор: [Mutopia Project № 760](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=760) (https://www.mutopiaproject.org/ftp/ScriabinA/O16/scriabine-op16-no2/). Лицензия: CC BY-SA.
- **Прелюдия, op. 16 № 3** — Александр Скрябин. Набор: [Mutopia Project № 761](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=761) (https://www.mutopiaproject.org/ftp/ScriabinA/O16/scriabine-op16-no3/). Лицензия: CC BY-SA.
- **Прелюдия, op. 16 № 4** — Александр Скрябин. Набор: [Mutopia Project № 762](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=762) (https://www.mutopiaproject.org/ftp/ScriabinA/O16/scriabine-op16-no4/). Лицензия: CC BY-SA.
- **Смерть Озе** — Эдвард Григ. Набор: [Mutopia Project № 246](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=246) (https://www.mutopiaproject.org/ftp/GriegE/O46/02-lamortdase/). Лицензия: Public Domain.
- **Шествие гномов** — Эдвард Григ. Набор: [Mutopia Project № 2014](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2014) (https://www.mutopiaproject.org/ftp/GriegE/O54/Troldtog/). Лицензия: Public Domain.
- **Свадебный день в Трольхаугене** — Эдвард Григ. Набор: [Mutopia Project № 781](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=781) (https://www.mutopiaproject.org/ftp/GriegE/O65/troldhaugen/). Лицензия: Public Domain.
- **Листок из альбома ми минор** — Эдвард Григ. Набор: [Mutopia Project № 2194](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2194) (https://www.mutopiaproject.org/ftp/GriegE/O12/No03_Albumblatt/). Лицензия: CC BY-SA.
- **Песня горца** — Эдвард Григ. Набор: [Mutopia Project № 1628](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1628) (https://www.mutopiaproject.org/ftp/GriegE/O73/7-MountaineersSong/). Лицензия: Public Domain.
- **Арабеска № 2** — Клод Дебюсси. Набор: [Mutopia Project № 1994](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1994) (https://www.mutopiaproject.org/ftp/DebussyC/L66/debussy_Arabesque_2/). Лицензия: CC BY-SA.
- **Звуки и запахи реют в вечернем воздухе** — Клод Дебюсси. Набор: [Mutopia Project № 2002](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2002) (https://www.mutopiaproject.org/ftp/DebussyC/L117/L117-prel-4/). Лицензия: CC BY-SA.
- **Гимнопедия № 2** — Эрик Сати. Набор: [Mutopia Project № 38](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=38) (https://www.mutopiaproject.org/ftp/SatieE/gymnopedie_2/). Лицензия: Public Domain.
- **Гимнопедия № 3** — Эрик Сати. Набор: [Mutopia Project № 39](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=39) (https://www.mutopiaproject.org/ftp/SatieE/gymnopedie_3/). Лицензия: Public Domain.
- **Гносьенна № 2** — Эрик Сати. Набор: [Mutopia Project № 2130](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2130) (https://www.mutopiaproject.org/ftp/SatieE/Gnossienne/no_2/). Лицензия: CC BY-SA.
- **Гносьенна № 3** — Эрик Сати. Набор: [Mutopia Project № 2131](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2131) (https://www.mutopiaproject.org/ftp/SatieE/Gnossienne/no_3/). Лицензия: CC BY-SA.
- **Тощий танец** — Эрик Сати. Набор: [Mutopia Project № 2022](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2022) (https://www.mutopiaproject.org/ftp/SatieE/Croquis/Danse/). Лицензия: CC BY-SA.
- **Турецкая тирольская** — Эрик Сати. Набор: [Mutopia Project № 2024](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2024) (https://www.mutopiaproject.org/ftp/SatieE/Croquis/Tyrolienne/). Лицензия: CC BY-SA.
- **Искренность** — Фридрих Бургмюллер. Набор: [Mutopia Project № 202](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=202) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-01/). Лицензия: Public Domain.
- **Пастораль** — Фридрих Бургмюллер. Набор: [Mutopia Project № 218](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=218) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-03/). Лицензия: Public Domain.
- **Маленькое собрание** — Фридрих Бургмюллер. Набор: [Mutopia Project № 219](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=219) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-04/). Лицензия: Public Domain.
- **Охота** — Фридрих Бургмюллер. Набор: [Mutopia Project № 220](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=220) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-09/). Лицензия: Public Domain.
- **Нежный цветок** — Фридрих Бургмюллер. Набор: [Mutopia Project № 221](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=221) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-10/). Лицензия: Public Domain.
- **Прощание** — Фридрих Бургмюллер. Набор: [Mutopia Project № 223](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=223) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-12/). Лицензия: Public Domain.
- **Утешение** — Фридрих Бургмюллер. Набор: [Mutopia Project № 224](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=224) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-13/). Лицензия: Public Domain.
- **Штирийский танец** — Фридрих Бургмюллер. Набор: [Mutopia Project № 225](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=225) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-14/). Лицензия: Public Domain.
- **Баллада** — Фридрих Бургмюллер. Набор: [Mutopia Project № 227](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=227) (https://www.mutopiaproject.org/ftp/BurgmullerJFF/O100/25EF-15/). Лицензия: Public Domain.
- **Элитные синкопы** — Скотт Джоплин. Набор: [Mutopia Project № 1540](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1540) (https://www.mutopiaproject.org/ftp/JoplinS/EliteSyncopations/). Лицензия: Public Domain.
- **Что-то происходит** — Скотт Джоплин. Набор: [Mutopia Project № 1541](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1541) (https://www.mutopiaproject.org/ftp/JoplinS/SomethingDoing/). Лицензия: Public Domain.
- **Регтайм Уолл-стрит** — Скотт Джоплин. Набор: [Mutopia Project № 1543](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1543) (https://www.mutopiaproject.org/ftp/JoplinS/WallStreetRag/). Лицензия: Public Domain.
- **Ананасовый регтайм** — Скотт Джоплин. Набор: [Mutopia Project № 1899](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1899) (https://www.mutopiaproject.org/ftp/JoplinS/PineappleRag/). Лицензия: Public Domain.
- **Регтайм прожектора** — Скотт Джоплин. Набор: [Mutopia Project № 275](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=275) (https://www.mutopiaproject.org/ftp/JoplinS/search/). Лицензия: Public Domain.
- **Регтайм Персик** — Скотт Джоплин. Набор: [Mutopia Project № 335](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=335) (https://www.mutopiaproject.org/ftp/JoplinS/peacherine/). Лицензия: Public Domain.
- **Лёгкие победители** — Скотт Джоплин. Набор: [Mutopia Project № 352](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=352) (https://www.mutopiaproject.org/ftp/JoplinS/winners/). Лицензия: Public Domain.
- **Бетина, вальс** — Скотт Джоплин. Набор: [Mutopia Project № 463](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=463) (https://www.mutopiaproject.org/ftp/JoplinS/bethena/). Лицензия: Public Domain.
- **Подсолнух** — Скотт Джоплин. Набор: [Mutopia Project № 465](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=465) (https://www.mutopiaproject.org/ftp/JoplinS/sun-flower-slow-drag/). Лицензия: Public Domain.
- **Сахарный тростник** — Скотт Джоплин. Набор: [Mutopia Project № 467](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=467) (https://www.mutopiaproject.org/ftp/JoplinS/sugar-cane/). Лицензия: Public Domain.
- **Утешение** — Скотт Джоплин. Набор: [Mutopia Project № 482](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=482) (https://www.mutopiaproject.org/ftp/JoplinS/solace/). Лицензия: Public Domain.
- **Евгения** — Скотт Джоплин. Набор: [Mutopia Project № 496](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=496) (https://www.mutopiaproject.org/ftp/JoplinS/eugenia/). Лицензия: Public Domain.
- **Шведский народный танец № 2** — Народная песня. Набор: [Mutopia Project № 820](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=820) (https://www.mutopiaproject.org/ftp/Traditional/traditioner_af_swenska_folk_dansar.1.2/). Лицензия: CC BY.
- **Шведский народный танец № 33** — Народная песня. Набор: [Mutopia Project № 825](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=825) (https://www.mutopiaproject.org/ftp/Traditional/traditioner_af_swenska_folk_dansar.1.33/). Лицензия: CC BY.
- **Шведский народный танец (часть II, № 15)** — Народная песня. Набор: [Mutopia Project № 832](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=832) (https://www.mutopiaproject.org/ftp/Traditional/traditioner_af_swenska_folk_dansar.2.15/). Лицензия: CC BY.
- **Шведский народный танец (часть III, № 12)** — Народная песня. Набор: [Mutopia Project № 870](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=870) (https://www.mutopiaproject.org/ftp/Traditional/traditioner_af_swenska_folk_dansar.3.12/). Лицензия: CC BY.
- **Гавот** — Георг Фридрих Гендель. Набор: [Mutopia Project № 151](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=151) (https://www.mutopiaproject.org/ftp/HandelGF/Aylesford/03-gavotte/). Лицензия: Public Domain.
- **Менуэт** — Георг Фридрих Гендель. Набор: [Mutopia Project № 161](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=161) (https://www.mutopiaproject.org/ftp/HandelGF/Aylesford/12-menuet/). Лицензия: Public Domain.
- **Ария** — Георг Фридрих Гендель. Набор: [Mutopia Project № 165](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=165) (https://www.mutopiaproject.org/ftp/HandelGF/Aylesford/16-airmitvar/). Лицензия: Public Domain.
- **Аллеманда** — Георг Фридрих Гендель. Набор: [Mutopia Project № 166](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=166) (https://www.mutopiaproject.org/ftp/HandelGF/Aylesford/17-allemande/). Лицензия: Public Domain.
- **Токката** — Георг Фридрих Гендель. Набор: [Mutopia Project № 152](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=152) (https://www.mutopiaproject.org/ftp/HandelGF/Aylesford/04-toccata/). Лицензия: Public Domain.
- **Сонатина** — Георг Фридрих Гендель. Набор: [Mutopia Project № 169](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=169) (https://www.mutopiaproject.org/ftp/HandelGF/Aylesford/20-sonatina/). Лицензия: Public Domain.
- **Музыка фейерверка: Ликование** — Георг Фридрих Гендель. Набор: [Mutopia Project № 1864](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1864) (https://www.mutopiaproject.org/ftp/HandelGF/BWV351/LaRej/). Лицензия: Public Domain.
- **Соната до мажор** — Доменико Скарлатти. Набор: [Mutopia Project № 139](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=139) (https://www.mutopiaproject.org/ftp/ScarlattiD/ds_sonate_c/). Лицензия: Public Domain.
- **Соната до минор, K. 11** — Доменико Скарлатти. Набор: [Mutopia Project № 141](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=141) (https://www.mutopiaproject.org/ftp/ScarlattiD/K11/sonatensatz/). Лицензия: Public Domain.
- **Соната ре мажор, K. 491** — Доменико Скарлатти. Набор: [Mutopia Project № 2088](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2088) (https://www.mutopiaproject.org/ftp/ScarlattiD/K491/scarlatti-k491/). Лицензия: CC BY-SA.
- **Соната соль мажор, K. 455** — Доменико Скарлатти. Набор: [Mutopia Project № 2104](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2104) (https://www.mutopiaproject.org/ftp/ScarlattiD/K455/scarlatti-k455/). Лицензия: CC BY-SA.
- **Дикари** — Жан-Филипп Рамо. Набор: [Mutopia Project № 407](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=407) (https://www.mutopiaproject.org/ftp/RameauJP/sauvages/). Лицензия: Public Domain.
- **Нежные жалобы** — Жан-Филипп Рамо. Набор: [Mutopia Project № 414](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=414) (https://www.mutopiaproject.org/ftp/RameauJP/plaintes/). Лицензия: Public Domain.
- **Тамбурин** — Жан-Филипп Рамо. Набор: [Mutopia Project № 487](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=487) (https://www.mutopiaproject.org/ftp/RameauJP/tambourin/). Лицензия: Public Domain.
- **Соната соль мажор, Hob. XVI:27, часть I** — Йозеф Гайдн. Набор: [Mutopia Project № 185](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=185) (https://www.mutopiaproject.org/ftp/HaydnFJ/HOB-XVI-27/hob-xvi-27-i-allegro-con-brio/). Лицензия: Public Domain.
- **Соната соль мажор, Hob. XVI:27, Менуэт** — Йозеф Гайдн. Набор: [Mutopia Project № 186](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=186) (https://www.mutopiaproject.org/ftp/HaydnFJ/HOB-XVI-27/hob-xvi-27-ii-menuet-trio/). Лицензия: Public Domain.
- **Соната соль мажор, Hob. XVI:27, Престо** — Йозеф Гайдн. Набор: [Mutopia Project № 187](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=187) (https://www.mutopiaproject.org/ftp/HaydnFJ/HOB-XVI-27/hob-xvi-27-iii-presto/). Лицензия: Public Domain.
- **Соната ми-бемоль мажор, Hob. XVI:28, часть I** — Йозеф Гайдн. Набор: [Mutopia Project № 210](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=210) (https://www.mutopiaproject.org/ftp/HaydnFJ/HOB-XVI-28/hob-xvi-28-i-allegro-moderato/). Лицензия: Public Domain.
- **Соната ми-бемоль мажор, Hob. XVI:28, Престо** — Йозеф Гайдн. Набор: [Mutopia Project № 212](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=212) (https://www.mutopiaproject.org/ftp/HaydnFJ/HOB-XVI-28/hob-xvi-28-iii-presto/). Лицензия: Public Domain.
- **Сонатина до мажор, op. 36 № 1, часть I** — Муцио Клементи. Набор: [Mutopia Project № 804](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=804) (https://www.mutopiaproject.org/ftp/ClementiM/O36/sonatina-1/). Лицензия: Public Domain.
- **Сонатина до мажор, op. 36 № 1, часть II** — Муцио Клементи. Набор: [Mutopia Project № 804](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=804) (https://www.mutopiaproject.org/ftp/ClementiM/O36/sonatina-1/). Лицензия: Public Domain.
- **Сонатина до мажор, op. 36 № 1, часть III** — Муцио Клементи. Набор: [Mutopia Project № 804](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=804) (https://www.mutopiaproject.org/ftp/ClementiM/O36/sonatina-1/). Лицензия: Public Domain.
- **«Ах, скажу я вам, мама»** — Муцио Клементи. Набор: [Mutopia Project № 1938](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1938) (https://www.mutopiaproject.org/ftp/ClementiM/O42/clementi-op42/). Лицензия: CC BY-SA.
- **Тамбурин (по Рамо)** — Муцио Клементи. Набор: [Mutopia Project № 1938](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1938) (https://www.mutopiaproject.org/ftp/ClementiM/O42/clementi-op42/). Лицензия: CC BY-SA.
- **Лёгкая соната № 1** — Ян Ладислав Дусик. Набор: [Mutopia Project № 1605](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1605) (https://www.mutopiaproject.org/ftp/DussekJL/O46/Dussek_Op46_1/). Лицензия: CC BY-SA.
- **Лёгкая соната № 2** — Ян Ладислав Дусик. Набор: [Mutopia Project № 1607](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1607) (https://www.mutopiaproject.org/ftp/DussekJL/O46/Dussek_Op46_2/). Лицензия: CC BY-SA.
- **Лёгкая соната № 4** — Ян Ладислав Дусик. Набор: [Mutopia Project № 1609](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1609) (https://www.mutopiaproject.org/ftp/DussekJL/O46/Dussek_Op46_4/). Лицензия: CC BY-SA.
- **Лёгкая соната № 5** — Ян Ладислав Дусик. Набор: [Mutopia Project № 1610](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1610) (https://www.mutopiaproject.org/ftp/DussekJL/O46/Dussek_Op46_5/). Лицензия: CC BY-SA.
- **Сонатина op. 20 № 1, Аллегро** — Фридрих Кулау. Набор: [Mutopia Project № 232](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=232) (https://www.mutopiaproject.org/ftp/KuhlauF/O20/sonatine-1-allegro/). Лицензия: Public Domain.
- **Сонатина op. 20 № 1, Анданте** — Фридрих Кулау. Набор: [Mutopia Project № 233](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=233) (https://www.mutopiaproject.org/ftp/KuhlauF/O20/sonatine-1-andante/). Лицензия: Public Domain.
- **Сонатина op. 20 № 1, Рондо** — Фридрих Кулау. Набор: [Mutopia Project № 234](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=234) (https://www.mutopiaproject.org/ftp/KuhlauF/O20/sonatine-1-rondo/). Лицензия: Public Domain.
- **Мелодический этюд № 1, op. 840** — Карл Черни. Набор: [Mutopia Project № 2146](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2146) (https://www.mutopiaproject.org/ftp/CzernyC/O840/op840-1/). Лицензия: Public Domain.
- **Мелодический этюд № 3, op. 840** — Карл Черни. Набор: [Mutopia Project № 2148](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2148) (https://www.mutopiaproject.org/ftp/CzernyC/O840/op840-3/). Лицензия: Public Domain.
- **Мелодический этюд № 4, op. 840** — Карл Черни. Набор: [Mutopia Project № 2149](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2149) (https://www.mutopiaproject.org/ftp/CzernyC/O840/op840-4/). Лицензия: Public Domain.
- **Мелодический этюд № 10, op. 840** — Карл Черни. Набор: [Mutopia Project № 2177](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2177) (https://www.mutopiaproject.org/ftp/CzernyC/O840/op840-10/). Лицензия: Public Domain.
- **Песня без слов «Венецианская гондола», op. 19 № 6** — Феликс Мендельсон. Набор: [Mutopia Project № 1679](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1679) (https://www.mutopiaproject.org/ftp/Mendelssohn-BartholdyF/O19/Lieder-ohne-Worte-Venetianisches-Gondellied-Op19-No6/). Лицензия: CC BY.
- **Песня без слов «Венецианская гондола», op. 30 № 6** — Феликс Мендельсон. Набор: [Mutopia Project № 1741](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1741) (https://www.mutopiaproject.org/ftp/Mendelssohn-BartholdyF/O30/LiederOhneWorte_-_Op30_No6/). Лицензия: Public Domain.
- **Песня без слов, op. 85 № 1** — Феликс Мендельсон. Набор: [Mutopia Project № 1744](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1744) (https://www.mutopiaproject.org/ftp/Mendelssohn-BartholdyF/O85/LiederOhneWorte_-_Op85_No1/). Лицензия: Public Domain.
- **Песня без слов, op. 102 № 3** — Феликс Мендельсон. Набор: [Mutopia Project № 589](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=589) (https://www.mutopiaproject.org/ftp/Mendelssohn-BartholdyF/O102/SongWW_opus102no3/). Лицензия: Public Domain.
- **Песня без слов «Народная песня», op. 53 № 5** — Феликс Мендельсон. Набор: [Mutopia Project № 592](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=592) (https://www.mutopiaproject.org/ftp/Mendelssohn-BartholdyF/O53/SongWW_opus53no5/). Лицензия: Public Domain.
- **Свадебный марш** — Феликс Мендельсон. Набор: [Mutopia Project № 2198](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2198) (https://www.mutopiaproject.org/ftp/Mendelssohn-BartholdyF/O61/Sommernachtstraum-wedding-march/). Лицензия: CC BY-SA.
- **Картинки с выставки: Прогулка** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Гном** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Старый замок** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Тюильрийский сад** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Быдло** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Балет невылупившихся птенцов** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Лиможский рынок** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Избушка на курьих ножках** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Картинки с выставки: Богатырские ворота** — Модест Мусоргский. Набор: [Mutopia Project № 475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=475) (https://www.mutopiaproject.org/ftp/MussorgskyM/pictures-at-an-exhibition/). Лицензия: CC BY-SA.
- **Экспромт, op. 11 № 1** — Николай Римский-Корсаков. Набор: [Mutopia Project № 1382](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1382) (https://www.mutopiaproject.org/ftp/Rimsky-KorsakovN/O11/rimsky-korsakov-op11-1/). Лицензия: CC BY-SA.
- **Скерцино, op. 11 № 3** — Николай Римский-Корсаков. Набор: [Mutopia Project № 1530](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1530) (https://www.mutopiaproject.org/ftp/Rimsky-KorsakovN/O11/rimsky-korsakov-op11-3/). Лицензия: CC BY-SA.
- **Этюд, op. 11 № 4** — Николай Римский-Корсаков. Набор: [Mutopia Project № 1600](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1600) (https://www.mutopiaproject.org/ftp/Rimsky-KorsakovN/O11/rimsky-korsakov-op11-4/). Лицензия: CC BY-SA.
- **Фуга на тему B-A-C-H** — Николай Римский-Корсаков. Набор: [Mutopia Project № 1271](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1271) (https://www.mutopiaproject.org/ftp/Rimsky-KorsakovN/Rimsky/). Лицензия: Public Domain.
- **Прелюдия, op. 31 № 1** — Шарль-Валантен Алькан. Набор: [Mutopia Project № 1731](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1731) (https://www.mutopiaproject.org/ftp/AlkanCV/O31/alkan-op31-1/). Лицензия: CC BY-SA.
- **Токкатина, op. 75** — Шарль-Валантен Алькан. Набор: [Mutopia Project № 2163](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2163) (https://www.mutopiaproject.org/ftp/AlkanCV/O75/toccatina/). Лицензия: CC BY-SA.
- **На прекрасном голубом Дунае (тема)** — Иоганн Штраус (сын). Набор: [Mutopia Project № 519](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=519) (https://www.mutopiaproject.org/ftp/StraussJJ/O314/blue_danube/). Лицензия: CC BY-SA.
- **Гром и молния, полька** — Иоганн Штраус (сын). Набор: [Mutopia Project № 610](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=610) (https://www.mutopiaproject.org/ftp/StraussJJ/O324/blitz/). Лицензия: Public Domain.
- **Кармен: Увертюра** — Жорж Бизе. Набор: [Mutopia Project № 635](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=635) (https://www.mutopiaproject.org/ftp/BizetG/prelude/). Лицензия: CC BY-SA.
- **Антракт** — Жорж Бизе. Набор: [Mutopia Project № 649](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=649) (https://www.mutopiaproject.org/ftp/BizetG/actii/). Лицензия: CC BY-SA.
- **Вашингтон пост** — Джон Филип Соуза. Набор: [Mutopia Project № 1321](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1321) (https://www.mutopiaproject.org/ftp/SousaJP/sousa_washington_post/). Лицензия: CC BY-SA.
- **Звёзды и полосы навсегда** — Джон Филип Соуза. Набор: [Mutopia Project № 626](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=626) (https://www.mutopiaproject.org/ftp/SousaJP/TheStarsAndStripesForever/). Лицензия: Public Domain.
- **Колокол свободы** — Джон Филип Соуза. Набор: [Mutopia Project № 625](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=625) (https://www.mutopiaproject.org/ftp/SousaJP/TheLibertyBell/). Лицензия: Public Domain.
- **Эль Капитан** — Джон Филип Соуза. Набор: [Mutopia Project № 600](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=600) (https://www.mutopiaproject.org/ftp/SousaJP/ElCapitanMarch/). Лицензия: Public Domain.
- **Регтайм Сент-Луис** — Том Тёрпин. Набор: [Mutopia Project № 369](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=369) (https://www.mutopiaproject.org/ftp/TurpinT/turpin/). Лицензия: Public Domain.
- **Гарлемский регтайм** — Том Тёрпин. Набор: [Mutopia Project № 443](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=443) (https://www.mutopiaproject.org/ftp/TurpinT/turpinhar/). Лицензия: Public Domain.
- **Времена года: Весна, часть I** — Антонио Вивальди. Набор: [Mutopia Project № 301](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=301) (https://www.mutopiaproject.org/ftp/VivaldiA/O8/spring/). Лицензия: CC BY-SA.
- **Времена года: Лето, часть III** — Антонио Вивальди. Набор: [Mutopia Project № 336](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=336) (https://www.mutopiaproject.org/ftp/VivaldiA/O8/summer/). Лицензия: CC BY-SA.
- **Времена года: Осень, часть I** — Антонио Вивальди. Набор: [Mutopia Project № 350](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=350) (https://www.mutopiaproject.org/ftp/VivaldiA/O8/autumn/). Лицензия: CC BY-SA.
- **Времена года: Зима, часть I** — Антонио Вивальди. Набор: [Mutopia Project № 351](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=351) (https://www.mutopiaproject.org/ftp/VivaldiA/O8/winter/). Лицензия: CC BY-SA.
- **Застольная из «Травиаты»** — Джузеппе Верди. Набор: [Mutopia Project № 1215](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1215) (https://www.mutopiaproject.org/ftp/VerdiG/Traviata_02/). Лицензия: Public Domain.
- **Каприс № 24** — Никколо Паганини. Набор: [Mutopia Project № 2000](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2000) (https://www.mutopiaproject.org/ftp/PaganiniN/O1/Caprice_24/). Лицензия: CC BY-SA.
- **Лунная соната, часть III** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Аппассионата, часть III** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Этюд op. 25 № 11 («Зимний ветер»)** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Героический полонез op. 53** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Скерцо № 2, op. 31** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Большой блестящий вальс op. 18** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Грёзы любви № 3** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Мазепа** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Кампанелла** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Венгерская рапсодия № 2** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Паспье** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Менуэт (Бергамасская сюита)** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Прелюдия (Бергамасская сюита)** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Соната № 1, часть I** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Венгерский танец № 5** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Времена года: Декабрь** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Соната D. 960, часть III** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Фантазия «Скиталец», часть I** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Фантазия «Скиталец», часть II** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Фантазия «Скиталец», часть III** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Фантазия «Скиталец», часть IV** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: Creative Commons Attribution-ShareAlike 3.0 Germany (CC BY-SA 3.0 DE).
- **Прелюдия** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Танго** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Малагенья** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Серенада** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Капричо** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сортсико** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Гранада** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Каталония** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Севилья** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Кадис** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Астурия** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Арагон** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Кастилия** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Куба** — Исаак Альбенис. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия и фуга ре мажор, ХТК I, BWV 850** — Иоганн Себастьян Бах. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **«Исламей», восточная фантазия** — Милий Балакирев. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 5, часть II (Адажио)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 11, часть I (Аллегро)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 11, часть II (Адажио)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 11, часть III (Рондо)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 11, часть IV** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **«Аврора», часть I (Аллегро)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **«Аврора», часть II (Адажио)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **«Аврора», часть III (Рондо)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Аппассионата, часть I** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 26, часть I «Прощание»** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 26, часть II «Отсутствие»** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 26, часть III «Возвращение»** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 27, часть I** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 27, часть II** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Хаммерклавир, часть I (Аллегро)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Хаммерклавир, часть II (Скерцо)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Хаммерклавир, часть III (Адажио)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Хаммерклавир, часть IV (Фуга)** — Людвиг ван Бетховен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **В монастыре** — Александр Бородин. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Интермеццо** — Александр Бородин. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Мазурка № 1** — Александр Бородин. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Мазурка № 2** — Александр Бородин. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ноктюрн** — Александр Бородин. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 1, часть II (Анданте)** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 1, часть III (Скерцо)** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 1, часть IV (Финал)** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Фантазия op. 116 № 2 (интермеццо)** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Фантазия op. 116 № 6 (интермеццо)** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Интермеццо ми-бемоль мажор, op. 117 № 1** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Интермеццо си-бемоль минор, op. 117 № 2** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Рапсодия ми-бемоль мажор, op. 119 № 4** — Иоганнес Брамс. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Жемчужины** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Источник** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Взволнованность** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Быстрота** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Пробуждение в лесу** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Гроза** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сильфы** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Разлука** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня прядильщицы** — Фридрих Бургмюллер. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Мазурка си-бемоль мажор, op. 7 № 1** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Мазурка ля минор, op. 7 № 2** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Баллада № 1 соль минор, op. 23** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Этюд фа мажор, op. 25 № 3** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Этюд ля минор, op. 25 № 4** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Этюд «Океан», op. 25 № 12** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ноктюрн до-диез минор, op. 27 № 1** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Мазурка ре мажор, op. 33 № 2** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Мазурка си минор, op. 33 № 4** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия до мажор, op. 28 № 1** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия ре мажор, op. 28 № 5** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия ля мажор, op. 28 № 7** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия си мажор, op. 28 № 11** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия ми-бемоль минор, op. 28 № 14** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия ля-бемоль мажор, op. 28 № 17** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия си-бемоль мажор, op. 28 № 21** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 2, часть I** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 2, Скерцо (часть II)** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната № 2, Похоронный марш (часть III)** — Фредерик Шопен. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 2, часть I** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 2, часть II** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 2, часть III** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 3, часть I** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 3, часть II** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 3, часть III** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 4, часть I** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 4, часть II** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 4, часть III** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 5, часть I** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 5, часть II** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 5, часть III** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 6, часть I** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Сонатина op. 36 № 6, часть II** — Муцио Клементи. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Доктор Градус ад Парнассум** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Колыбельная слонёнка** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Серенада кукле** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Снег танцует** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Маленький пастух** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Кек-уок Голливога** — Клод Дебюсси. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Транскрипция танго Альбениса** — Леопольд Годовский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Испанский танец № 2 «Восточный»** — Энрике Гранадос. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Испанский танец № 3 «Сарабанда»** — Энрике Гранадос. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Испанский танец № 4 «Вилланеска»** — Энрике Гранадос. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Вальс, op. 12 № 2** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ночной сторож, op. 12 № 3** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Танец эльфов, op. 12 № 4** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Колыбельная, op. 38 № 1** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Халлинг, op. 38 № 4** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Бабочка, op. 43 № 1** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Одинокий странник, op. 43 № 2** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Пташка, op. 43 № 4** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **К весне, op. 43 № 6** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Норвежское шествие, op. 54 № 2** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ручеёк, op. 62 № 4** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Давным-давно, op. 71 № 1** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Проказник, op. 71 № 3** — Эдвард Григ. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната до мажор, Hob. XVI:7, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната до мажор, Hob. XVI:7, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната до мажор, Hob. XVI:7, часть III** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната соль мажор, Hob. XVI:8, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната соль мажор, Hob. XVI:8, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната соль мажор, Hob. XVI:8, часть III** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната соль мажор, Hob. XVI:8, часть IV** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната фа мажор, Hob. XVI:9, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната фа мажор, Hob. XVI:9, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната фа мажор, Hob. XVI:9, часть III** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ре мажор, Hob. XVI:33, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ре мажор, Hob. XVI:33, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ре мажор, Hob. XVI:33, часть III** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната до мажор, Hob. XVI:35, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната до мажор, Hob. XVI:35, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната до мажор, Hob. XVI:35, часть III** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната соль мажор, Hob. XVI:40, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната соль мажор, Hob. XVI:40, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ля-бемоль мажор, Hob. XVI:43, часть I** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ля-бемоль мажор, Hob. XVI:43, часть II** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ля-бемоль мажор, Hob. XVI:43, часть III** — Йозеф Гайдн. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Большой этюд по Паганини № 1** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Большой этюд по Паганини № 2** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Большой этюд по Паганини № 4** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Большой этюд по Паганини № 5** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Большой этюд по Паганини № 6** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Трансцендентный этюд № 5 «Блуждающие огни»** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Трансцендентный этюд № 8 «Дикая охота»** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Венгерская рапсодия № 9 «Карнавал в Пеште»** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Венгерская рапсодия № 10** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Венгерская рапсодия № 12** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Венгерская рапсодия № 15 (Марш Ракоци)** — Ференц Лист. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 19 № 1** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 19 № 2** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 19 № 3** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 19 № 4** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 19 № 5** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 30 № 1** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 30 № 2** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 30 № 3** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 30 № 4** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов, op. 30 № 5** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов «Траурный марш», op. 62 № 3** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Песня без слов «Утренняя песня», op. 62 № 4** — Феликс Мендельсон. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Искры, op. 36 № 6** — Мориц Мошковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 311, часть I** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 311, часть III** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 330, часть I** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 330, часть II** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 330, часть III** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 332, часть I** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 332, часть II** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 332, часть III** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 333, часть I** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 333, часть II** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 333, часть III** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 570, часть I** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 570, часть II** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 570, часть III** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната K. 331, часть II (Менуэт)** — Вольфганг Амадей Моцарт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Игра воды** — Морис Равель. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Зеркала: Ночные мотыльки** — Морис Равель. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ночной Гаспар: Ундина** — Морис Равель. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ночной Гаспар: Виселица** — Морис Равель. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Ночной Гаспар: Скарбо** — Морис Равель. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия ре минор, op. 23 № 3** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия до минор, op. 23 № 7** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия до мажор, op. 32 № 1** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Прелюдия ре-бемоль мажор, op. 32 № 13** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Этюд-картина ре минор, op. 33 № 5** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Этюд-картина ми-бемоль минор, op. 33 № 6** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Этюд-картина соль минор, op. 33 № 8** — Сергей Рахманинов. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Музыкальный момент № 1, op. 94** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Музыкальный момент № 2, op. 94** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Музыкальный момент № 4, op. 94** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Музыкальный момент № 5, op. 94** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Музыкальный момент № 6, op. 94** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ля минор, D. 784, часть I (Аллегро)** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ля минор, D. 784, часть II (Анданте)** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната ля минор, D. 784, часть III (Аллегро вивачи)** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Экспромт D. 935 № 1** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Экспромт D. 935 № 2** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Экспромт D. 935 № 3** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Экспромт D. 935 № 4** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната D. 960, часть II (Анданте)** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Соната D. 960, часть IV (Финал)** — Франц Шуберт. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Грёзы** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Жмурки** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Просящий ребёнок** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: У камина** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Верхом на палочке** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Почти слишком серьёзно** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Пугало** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Засыпающий ребёнок** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: Поэт говорит** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Детские сцены: О чужих странах** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 1** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 2** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 3** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 4** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 5** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 6** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 7** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Крейслериана № 8** — Роберт Шуман. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Шум весны, op. 32 № 3** — Кристиан Синдинг. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Май. Белые ночи** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Июнь. Баркарола** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Июль. Песнь косаря** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Сентябрь. Охота** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Октябрь. Осенняя песнь** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Ноябрь. На тройке** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Март. Песня жаворонка** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.
- **Времена года: Апрель. Подснежник** — Пётр Чайковский. Набор: piano-midi.de, Bernd Krüger (http://www.piano-midi.de). Лицензия: CC BY-SA 3.0 DE.


## Godot-версия: что внутри

Перспектива и фейд клавиш, рояль Salamander и 11 синтезаторных голосов (орган, электропиано и др.), 4/6/7 дорожек, пять уровней сложности, папки произведений, «Кастомные», импорт MIDI (кнопка или перетаскивание файла на ПК) и редактор уровней с пометкой «ручной».
Также: импорт MusicXML/MXL/ABC, общий аккаунт Drakkkkon (рекорды и звёзды, Firebase REST) и обновление каталога песен по update.json (кнопка в настройках).
Сборка: `GODOT=... sh tools/build_godot.sh apk|win`. Ключ подписи в репозиторий не кладётся.

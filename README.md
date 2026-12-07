# Аллегро

Вертикальная музыкальная ритм-игра по классике (в духе Pianista) для Android и Windows.
Играть в браузере: https://drakkkkon.github.io/Allegro/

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

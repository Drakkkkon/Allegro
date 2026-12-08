# Аллегро

Ритм-игра на фортепианной классике: пять уровней сложности, 4/6/7 дорожек, перспектива и фейд клавиш, рояль Salamander и синтезаторные голоса, папки произведений, портреты композиторов, импорт MIDI/MusicXML/ABC, редактор уровней, общий аккаунт Drakkkkon.

С версии 2.0.0 игра — приложение на Godot 4.3 (Android и Windows). Прежняя веб-версия и оболочка Android лежат в ветке `legacy-web`.

## Сборка
`GODOT=/путь/к/godot sh tools/build_godot.sh apk|win` (нужны шаблоны экспорта Godot 4.3). Данные игры (`songs/`, `sounds/piano/`) подкладываются в `godot/data`. Для подписи APK задайте `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD`; ключ в репозиторий не кладётся.

## Каталог
`tools/build_songs.py`, `tools/build_groups.py`, `tools/new_pm.py` собирают каталог из `midi/` (piano-midi.de, CC BY-SA 3.0 DE и общественное достояние). Каталог на устройстве можно обновить кнопкой в настройках.

## Портреты
`godot/portraits/` — общественное достояние; авторы и ссылки в `godot/portraits/SOURCES.txt`.

## Источники нот

Mutopia Project (общественное достояние / CC), piano-midi.de, Bernd Krüger (CC BY-SA 3.0 DE) и MAESTRO v3.0.0, Google Magenta
(записи участников Международного конкурса пианистов-е, CC BY-NC-SA 4.0: пьесы с идентификаторами `mx_*`; только для некоммерческого использования,
с указанием авторства и на тех же условиях). Подробный источник каждой пьесы указан в `songs/catalog.json`.

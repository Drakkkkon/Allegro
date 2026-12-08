#!/bin/sh
# Подкладывает данные игры в проект Godot (godot/data) и при желании собирает APK / exe.
# Использование: sh tools/build_godot.sh [data|apk|win]   Нужны: Godot 4.3 (переменная GODOT) и шаблоны экспорта.
set -e
cd "$(dirname "$0")/.."
G=${GODOT:-godot}
mkdir -p godot/data/songs godot/data/piano
cp songs/*.json godot/data/songs/ && rm -f godot/data/songs/catalog.json godot/data/songs/bounds.json
cp songs/bounds.json godot/data/songs/bounds.json
cp sounds/piano/*.ogg godot/data/piano/
echo "данные: $(ls godot/data/songs | wc -l) файлов песен"
# Режим «Pianista · записи»: каталог и автокарты берутся из репозитория, а записи (.ogg) — только из локального пака:
#   PIANISTA_PACK=/путь/к/import_pack sh tools/build_godot.sh apk
mkdir -p godot/data/pianista/charts godot/data/pianista/audio
cp pianista/tracks.json godot/data/pianista/
cp pianista/charts/*.json godot/data/pianista/charts/
if [ -n "$PIANISTA_PACK" ] && [ -d "$PIANISTA_PACK/audio" ]; then
  for id in $(python3 -I -c "import json;print(' '.join(str(t['id']) for t in json.load(open('pianista/tracks.json'))))"); do
    [ -f "$PIANISTA_PACK/audio/$id.ogg" ] && cp "$PIANISTA_PACK/audio/$id.ogg" godot/data/pianista/audio/
  done
fi
echo "Pianista: карт $(ls godot/data/pianista/charts | wc -l), записей $(ls godot/data/pianista/audio | wc -l)"
case "${1:-data}" in
  apk) (cd godot && $G --headless --import >/dev/null 2>&1; mkdir -p ../build && $G --headless --export-release Android ../build/Allegro_godot.apk) ;;
  win) (cd godot && $G --headless --import >/dev/null 2>&1; mkdir -p ../build && $G --headless --export-release Windows ../build/Allegro_godot.exe) ;;
esac

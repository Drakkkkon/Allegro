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
case "${1:-data}" in
  apk) (cd godot && $G --headless --import >/dev/null 2>&1; mkdir -p ../build && $G --headless --export-release Android ../build/Allegro_godot.apk) ;;
  win) (cd godot && $G --headless --import >/dev/null 2>&1; mkdir -p ../build && $G --headless --export-release Windows ../build/Allegro_godot.exe) ;;
esac

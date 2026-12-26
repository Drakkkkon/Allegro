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
# Без пака Pianista (публичная сборка) — открытые записи из pianista_open/: свои .ogg, свои карты и подписи исполнителей
if [ -z "$PIANISTA_PACK" ] && [ -d pianista_open/audio ]; then
  cp pianista_open/audio/*.ogg godot/data/pianista/audio/
  cp pianista_open/charts/*.json godot/data/pianista/charts/
  python3 -I - <<'PY'
import json
t=json.load(open('pianista/tracks.json',encoding='utf-8'))
o={x['id']:x for x in json.load(open('pianista_open/tracks.json',encoding='utf-8'))}
for x in t:
    if x['id'] in o:
        x['length_ms']=o[x['id']]['length_ms']; x['credit']='%s · %s'%(o[x['id']]['performer'],o[x['id']]['license'])
json.dump(t,open('godot/data/pianista/tracks.json','w',encoding='utf-8'),ensure_ascii=False)
PY
fi
echo "Pianista: карт $(ls godot/data/pianista/charts | wc -l), записей $(ls godot/data/pianista/audio | wc -l)"
case "${1:-data}" in
  apk) (cd godot && $G --headless --import >/dev/null 2>&1; mkdir -p ../build && $G --headless --export-release Android ../build/Allegro_godot.apk) ;;
  win) (cd godot && $G --headless --import >/dev/null 2>&1; mkdir -p ../build && $G --headless --export-release Windows ../build/Allegro_godot.exe) ;;
esac

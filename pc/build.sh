#!/bin/sh
# Сборка портативной версии для Windows: ELECTRON_DIR — распакованный electron-vX-win32-x64.zip
# ELECTRON_DIR=… sh pc/build.sh Allegro_v1.0.0_Windows
set -e
NAME="$1"; ROOT=$(cd "$(dirname "$0")/.." && pwd); OUT=$(realpath -m "$NAME")
rm -rf "$OUT"; cp -r "$ELECTRON_DIR" "$OUT"
mv "$OUT/electron.exe" "$OUT/Аллегро.exe"
rm -f "$OUT/resources/default_app.asar"
find "$OUT/locales" -name '*.pak' ! -name 'ru.pak' ! -name 'en-US.pak' -delete
A="$OUT/resources/app"; mkdir -p "$A/web"
cp "$ROOT/pc/main.js" "$ROOT/pc/preload.js" "$ROOT/pc/package.json" "$A/"
(cd "$ROOT" && cp -r index.html icon.png update.json css js fonts img songs sounds "$A/web/")
rm -f "$A/web/songs/catalog.json"
echo "Готово: $OUT"

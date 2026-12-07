#!/usr/bin/env python3
"""Собирает update.json — список файлов игры с SHA-256.
Приложения (Android и ПК) скачивают из облака только изменившиеся файлы.

  python3 tools/make_update.py          — просто пересчитать
  python3 tools/make_update.py --bump   — поднять версию на 0.0.1 (так делает add_song.py)
  python3 tools/make_update.py --min-shell 10000 — какой минимальной версии APK/exe нужен этот контент
"""
import argparse, hashlib, json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INCLUDE = ['index.html', 'icon.png', 'css', 'js', 'fonts', 'img', 'songs', 'sounds']
SKIP = {'songs/catalog.json'}


def sha(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(65536), b''):
            h.update(chunk)
    return h.hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--bump', action='store_true')
    ap.add_argument('--min-shell', type=int)
    a = ap.parse_args()
    vpath = os.path.join(ROOT, 'js', 'version.js')
    src = open(vpath, encoding='utf-8').read()
    ver = re.search(r"version:\s*'([\d.]+)'", src).group(1)
    if a.bump:
        x, y, z = map(int, ver.split('.'))
        ver = '%d.%d.%d' % (x, y, z + 1)
    code = int('%d%02d%02d' % tuple(map(int, ver.split('.'))))
    src = re.sub(r"version:\s*'[\d.]+'", "version: '%s'" % ver, src)
    src = re.sub(r"code:\s*\d+", "code: %d" % code, src)
    open(vpath, 'w', encoding='utf-8').write(src)

    old = {}
    upath = os.path.join(ROOT, 'update.json')
    if os.path.exists(upath):
        old = json.load(open(upath, encoding='utf-8'))
    files = {}
    for item in INCLUDE:
        p = os.path.join(ROOT, item)
        if os.path.isfile(p):
            files[item] = sha(p)
        elif os.path.isdir(p):
            for dp, _, fns in os.walk(p):
                for fn in sorted(fns):
                    rel = os.path.relpath(os.path.join(dp, fn), ROOT).replace(os.sep, '/')
                    if rel not in SKIP and not fn.startswith('.'):
                        files[rel] = sha(os.path.join(dp, fn))
    shell = {}
    for rel in ('pc/main.js', 'pc/preload.js', 'pc/package.json'):
        shell[rel] = sha(os.path.join(ROOT, rel))
    out = {'version': ver, 'code': code,
           'minShell': a.min_shell or old.get('minShell', 10000),
           'files': dict(sorted(files.items())),
           'shell': shell,
           'pcShell': int(re.search(r'const SHELL = (\d+)', open(os.path.join(ROOT, 'pc', 'main.js'), encoding='utf-8').read()).group(1)),
           'pcZip': old.get('pcZip', '')}
    json.dump(out, open(upath, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('update.json: версия', ver, 'файлов', len(files))


if __name__ == '__main__':
    main()

"""Добавить произведение в «Аллегро» без пересборки приложения.

  python3 tools/add_song.py путь/к/файлу.mid --title "Лунная соната" --composer "Л. ван Бетховен" [--id moon] [--factor 1.0]

Что делает: копирует MIDI в midi/, добавляет запись в songs/catalog.json и пересобирает songs/
(ноты, карты «Простой» и «Сложный», список songs/index.json), затем обновляет update.json.
После этого достаточно отправить изменения на GitHub — игра на телефоне и ПК скачает новое произведение сама.
--factor ускоряет (>1) или замедляет (<1) темп MIDI, если он записан без темпа исполнения.
Дорожки MIDI: --melody N (правая рука, по умолчанию 1), --bass N (левая рука, по умолчанию 2).
"""
import argparse, json, os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('midi'); ap.add_argument('--title', required=True); ap.add_argument('--composer', required=True)
    ap.add_argument('--id'); ap.add_argument('--factor', type=float, default=1.0)
    ap.add_argument('--melody', type=int); ap.add_argument('--bass', type=int); ap.add_argument('--source', default='')
    ap.add_argument('--split', type=int, help='нота MIDI, ниже которой правая рука считается аккомпанементом')
    a = ap.parse_args()
    sid = a.id or re.sub(r'[^a-z0-9]+', '_', os.path.splitext(os.path.basename(a.midi))[0].lower()).strip('_')[:32]
    cat_path = os.path.join(ROOT, 'songs', 'catalog.json')
    cat = json.load(open(cat_path, encoding='utf-8'))
    if any(c['id'] == sid for c in cat):
        sys.exit('Произведение с id «%s» уже есть — укажите другой --id' % sid)
    name = os.path.basename(a.midi)
    shutil.copyfile(a.midi, os.path.join(ROOT, 'midi', name))
    entry = dict(id=sid, file=name, title=a.title, composer=a.composer, factor=a.factor, source=a.source)
    if a.melody is not None: entry['melody'] = a.melody
    if a.bass is not None: entry['bass'] = a.bass
    if a.split is not None: entry['split'] = a.split
    cat.append(entry)
    json.dump(cat, open(cat_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    subprocess.check_call([sys.executable, os.path.join(ROOT, 'tools', 'build_songs.py')])
    subprocess.check_call([sys.executable, os.path.join(ROOT, 'tools', 'make_update.py'), '--bump'])
    print('Готово: «%s» добавлено. Отправьте изменения на GitHub.' % a.title)

if __name__ == '__main__':
    main()

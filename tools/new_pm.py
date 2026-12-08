#!/usr/bin/env python3
"""Добавляет в songs/catalog.json пьесы из зеркала piano-midi.de (CC BY-SA 3.0 DE) с русскими названиями.
Запуск: python3 tools/new_pm.py /путь/к/cpm   (затем tools/build_songs.py и tools/build_groups.py)"""
import csv, json, os, re, shutil, sys
SRC = sys.argv[1]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CP = os.path.join(ROOT, 'songs', 'catalog.json')
COMP = {'Albeniz': ('Исаак Альбенис', 'Испания', '1860–1909'), 'Bach': ('Иоганн Себастьян Бах', 'Германия', '1685–1750'),
 'Balakirev': ('Милий Балакирев', 'Россия', '1837–1910'), 'Beethoven': ('Людвиг ван Бетховен', 'Германия', '1770–1827'),
 'Borodin': ('Александр Бородин', 'Россия', '1833–1887'), 'Brahms': ('Иоганнес Брамс', 'Германия', '1833–1897'),
 'Burgmueller': ('Фридрих Бургмюллер', 'Германия', '1806–1874'), 'Chopin': ('Фредерик Шопен', 'Польша', '1810–1849'),
 'Clementi': ('Муцио Клементи', 'Италия', '1752–1832'), 'Debussy': ('Клод Дебюсси', 'Франция', '1862–1918'),
 'Godowsky': ('Леопольд Годовский', 'Польша', '1870–1938'), 'Granados': ('Энрике Гранадос', 'Испания', '1867–1916'),
 'Grieg': ('Эдвард Григ', 'Норвегия', '1843–1907'), 'Haydn': ('Йозеф Гайдн', 'Австрия', '1732–1809'),
 'Liszt': ('Ференц Лист', 'Венгрия', '1811–1886'), 'Mendelssohn': ('Феликс Мендельсон', 'Германия', '1809–1847'),
 'Moszkowski': ('Мориц Мошковский', 'Германия', '1854–1925'), 'Mozart': ('Вольфганг Амадей Моцарт', 'Австрия', '1756–1791'),
 'Mussorgsky': ('Модест Мусоргский', 'Россия', '1839–1881'), 'Rachmaninoff': ('Сергей Рахманинов', 'Россия', '1873–1943'),
 'Ravel': ('Морис Равель', 'Франция', '1875–1937'), 'Schubert': ('Франц Шуберт', 'Австрия', '1797–1828'),
 'Schumann': ('Роберт Шуман', 'Германия', '1810–1856'), 'Sinding': ('Кристиан Синдинг', 'Норвегия', '1856–1941'),
 'Tchaikovsky': ('Пётр Чайковский', 'Россия', '1840–1893')}
KEY = {'C': 'до', 'D': 'ре', 'E': 'ми', 'F': 'фа', 'G': 'соль', 'A': 'ля', 'B': 'си'}
def key(k):  # "Bb_major" → "си-бемоль мажор"
    n, mode = k.split('_'); t = KEY[n[0]]
    t += {'b': '-бемоль', '#': '-диез'}.get(n[1:], '')
    return t + (' мажор' if mode == 'major' else ' минор')
# stem → (title, group, groupTitle, order, full)   group=None: одиночная пьеса
R = {}
def add(stem, title, group=None, gtitle=None, order=0, full=False): R[stem] = (title, group, gtitle, order, full)
# Альбенис
for i, n in enumerate(['Прелюдия', 'Танго', 'Малагенья', 'Серенада', 'Капричо', 'Сортсико'], 1): add('alb_esp%d' % i, n, 'alb_esp', '«Испания», op. 165', i)
for i, n in enumerate(['Гранада', 'Каталония', 'Севилья', 'Кадис', 'Астурия', 'Арагон', 'Кастилия', 'Куба'], 1): add('alb_se%d' % i, n, 'alb_se', 'Испанская сюита, op. 47', i)
add('bach_850', 'Прелюдия и фуга ре мажор, ХТК I, BWV 850')
add('islamei', '«Исламей», восточная фантазия')
# Бетховен
add('beethoven_opus10_2', 'Соната № 5, часть II (Адажио)', 'b_son5', 'Соната № 5, op. 10 № 1', 2)
for i, n in enumerate(['часть I (Аллегро)', 'часть II (Адажио)', 'часть III (Рондо)', 'часть IV'], 1):
    add('beethoven_opus22_%d' % i, 'Соната № 11, ' + n, 'b_son11', 'Соната № 11, op. 22', i, True)
for i, n in enumerate(['часть I (Аллегро)', 'часть II (Адажио)', 'часть III (Рондо)'], 1): add('waldstein_%d' % i, '«Аврора», ' + n, 'waldstein', 'Соната № 21 «Аврора», op. 53', i, True)
add('appass_1', 'Аппассионата, часть I', 'appass', 'Аппассионата, op. 57', 1, True)
for i, n in enumerate(['«Прощание»', '«Отсутствие»', '«Возвращение»'], 1): add('beethoven_les_adieux_%d' % i, 'Соната № 26, часть %s %s' % ('I II III'.split()[i - 1], n), 'b_adieux', 'Соната № 26 «Прощальная», op. 81a', i, True)
for i in (1, 2): add('beethoven_opus90_%d' % i, 'Соната № 27, часть ' + 'I II'.split()[i - 1], 'b_son27', 'Соната № 27, op. 90', i, True)
for i, n in enumerate(['часть I (Аллегро)', 'часть II (Скерцо)', 'часть III (Адажио)', 'часть IV (Фуга)'], 1): add('beethoven_hammerklavier_%d' % i, 'Хаммерклавир, ' + n, 'b_hammer', 'Соната № 29 «Хаммерклавир», op. 106', i)
# Бородин
for i, n in enumerate(['В монастыре', 'Интермеццо', 'Мазурка № 1', 'Мазурка № 2', 'Грёзы', 'Серенада', 'Ноктюрн'], 1): add('bor_ps%d' % i, n, 'bor_ps', 'Маленькая сюита', i)
# Брамс
for i, n in enumerate(['часть II (Анданте)', 'часть III (Скерцо)', 'часть IV (Финал)'], 2): add('brahms_opus1_%d' % i, 'Соната № 1, ' + n, 'br_son1', 'Соната № 1, op. 1', i, True)
add('br_im2', 'Фантазия op. 116 № 2 (интермеццо)'); add('br_im6', 'Фантазия op. 116 № 6 (интермеццо)')
add('brahms_opus117_1', 'Интермеццо ми-бемоль мажор, op. 117 № 1'); add('brahms_opus117_2', 'Интермеццо си-бемоль минор, op. 117 № 2')
add('br_rhap', 'Рапсодия ми-бемоль мажор, op. 119 № 4')
# Бургмюллер
for s, n in [('perlen', 'Жемчужины'), ('quelle', 'Источник'), ('agitato', 'Взволнованность'), ('geschwindigkeit', 'Быстрота'), ('erwachen', 'Пробуждение в лесу'), ('gewitter', 'Гроза'), ('sylphen', 'Сильфы'), ('trennung', 'Разлука'), ('spinnerlied', 'Песня прядильщицы')]: add('burg_' + s, n, 'burg109', 'Двадцать пять этюдов, op. 109 (избранное)', 0)
# Шопен
add('chpn_op7_1', 'Мазурка си-бемоль мажор, op. 7 № 1'); add('chpn_op7_2', 'Мазурка ля минор, op. 7 № 2')
add('chpn_op23', 'Баллада № 1 соль минор, op. 23'); add('chpn_op25_e3', 'Этюд фа мажор, op. 25 № 3'); add('chpn_op25_e4', 'Этюд ля минор, op. 25 № 4'); add('chpn_op25_e12', 'Этюд «Океан», op. 25 № 12')
add('chpn_op27_1', 'Ноктюрн до-диез минор, op. 27 № 1'); add('chpn_op33_2', 'Мазурка ре мажор, op. 33 № 2'); add('chpn_op33_4', 'Мазурка си минор, op. 33 № 4')
for n, k in {1: 'до мажор', 5: 'ре мажор', 7: 'ля мажор', 11: 'си мажор', 14: 'ми-бемоль минор', 17: 'ля-бемоль мажор', 21: 'си-бемоль мажор'}.items(): add('chpn-p%d' % n, 'Прелюдия %s, op. 28 № %d' % (k, n))
for i, n in enumerate(['Гроб (часть I)', 'Скерцо (часть II)', 'Похоронный марш (часть III)'], 1): add('chpn_op35_%d' % i, 'Соната № 2, ' + n.replace('Гроб (часть I)', 'часть I'), 'ch_son2', 'Соната № 2, op. 35', i)
# Клементи
for k in range(2, 7):
    for p in range(1, 4 if k < 6 else 3): add('clementi_opus36_%d_%d' % (k, p), 'Сонатина op. 36 № %d, часть %s' % (k, 'I II III'.split()[p - 1]), 'cl_36_%d' % k, 'Сонатина op. 36 № %d' % k, p, True)
# Дебюсси
for i, n in enumerate(['Доктор Градус ад Парнассум', 'Колыбельная слонёнка', 'Серенада кукле', 'Снег танцует', 'Маленький пастух', 'Кек-уок Голливога'], 1): add('debussy_cc_%d' % i, n, 'deb_cc', 'Детский уголок', i)
# Годовский, Гранадос
add('god_alb_esp2', 'Транскрипция танго Альбениса'); add('gra_esp_2', 'Испанский танец № 2 «Восточный»'); add('gra_esp_3', 'Испанский танец № 3 «Сарабанда»'); add('gra_esp_4', 'Испанский танец № 4 «Вилланеска»')
# Григ
for s, n in [('walzer', 'Вальс, op. 12 № 2'), ('waechter', 'Ночной сторож, op. 12 № 3'), ('elfentanz', 'Танец эльфов, op. 12 № 4'), ('berceuse', 'Колыбельная, op. 38 № 1'), ('halling', 'Халлинг, op. 38 № 4'), ('butterfly', 'Бабочка, op. 43 № 1'), ('wanderer', 'Одинокий странник, op. 43 № 2'), ('voeglein', 'Пташка, op. 43 № 4'), ('spring', 'К весне, op. 43 № 6'), ('march', 'Норвежское шествие, op. 54 № 2'), ('brooklet', 'Ручеёк, op. 62 № 4'), ('once_upon_a_time', 'Давным-давно, op. 71 № 1'), ('kobold', 'Проказник, op. 71 № 3')]: add('grieg_' + s, n, 'gr_lyric', 'Лирические пьесы', 0)
# Гайдн
HN = {7: 'до мажор', 8: 'соль мажор', 9: 'фа мажор', 33: 'ре мажор', 35: 'до мажор', 40: 'соль мажор', 43: 'ля-бемоль мажор'}
for n, parts in {7: 3, 8: 4, 9: 3, 33: 3, 35: 3, 40: 2, 43: 3}.items():
    for p in range(1, parts + 1):
        stem = ('hay_40_%d' if n == 40 else 'haydn_%d' % n + '_%d') % p if n != 40 else 'hay_40_%d' % p
        add(stem, 'Соната %s, Hob. XVI:%d, часть %s' % (HN[n], n, 'I II III IV'.split()[p - 1]), 'hy_%d' % n, 'Соната %s, Hob. XVI:%d' % (HN[n], n), p, True)
# Лист
for i, n in [(1, 'Тремоло'), (2, 'Октавы'), (4, 'Аркадская'), (5, 'Охота'), (6, 'Тема и вариации')]: add('liz_et%d' % i, 'Большой этюд по Паганини № %d' % i)
add('liz_et_trans5', 'Трансцендентный этюд № 5 «Блуждающие огни»'); add('liz_et_trans8', 'Трансцендентный этюд № 8 «Дикая охота»')
add('liz_rhap09', 'Венгерская рапсодия № 9 «Карнавал в Пеште»'); add('liz_rhap10', 'Венгерская рапсодия № 10'); add('liz_rhap12', 'Венгерская рапсодия № 12'); add('liz_rhap15', 'Венгерская рапсодия № 15 (Марш Ракоци)')
# Мендельсон
for i in range(1, 6): add('mendel_op19_%d' % i, 'Песня без слов, op. 19 № %d' % i, 'me_sww', 'Песни без слов', 0)
for i in range(1, 6): add('mendel_op30_%d' % i, 'Песня без слов, op. 30 № %d' % i, 'me_sww', 'Песни без слов', 0)
add('mendel_op62_3', 'Песня без слов «Траурный марш», op. 62 № 3', 'me_sww', 'Песни без слов', 0); add('mendel_op62_4', 'Песня без слов «Утренняя песня», op. 62 № 4', 'me_sww', 'Песни без слов', 0)
add('mos_op36_6', 'Искры, op. 36 № 6')
# Моцарт
for k, (nm, ks) in {311: ('№ 8', 'ре мажор'), 330: ('№ 10', 'до мажор'), 332: ('№ 12', 'фа мажор'), 333: ('№ 13', 'си-бемоль мажор'), 570: ('№ 17', 'си-бемоль мажор')}.items():
    for p in range(1, 4):
        if k == 311 and p == 2: continue
        add('mz_%d_%d' % (k, p), 'Соната K. %d, часть %s' % (k, 'I II III'.split()[p - 1]), 'mz_%d' % k, 'Соната %s %s, K. %d' % (nm, ks, k), p, True)
add('mz_331_2', 'Соната K. 331, часть II (Менуэт)')
# Равель, Рахманинов
add('rav_eau', 'Игра воды'); add('ravel_miroirs_1', 'Зеркала: Ночные мотыльки'); add('rav_ondi', 'Ночной Гаспар: Ундина'); add('rav_gib', 'Ночной Гаспар: Виселица'); add('rav_scarbo', 'Ночной Гаспар: Скарбо')
add('rac_op23_3', 'Прелюдия ре минор, op. 23 № 3'); add('rac_op23_7', 'Прелюдия до минор, op. 23 № 7'); add('rac_op32_1', 'Прелюдия до мажор, op. 32 № 1'); add('rac_op32_13', 'Прелюдия ре-бемоль мажор, op. 32 № 13')
add('rac_op33_5', 'Этюд-картина ре минор, op. 33 № 5'); add('rac_op33_6', 'Этюд-картина ми-бемоль минор, op. 33 № 6'); add('rac_op33_8', 'Этюд-картина соль минор, op. 33 № 8')
# Шуберт
for i, n in enumerate(['до-диез минор', 'до-диез минор', 'фа минор', 'до-диез минор', 'фа минор', 'ля-бемоль мажор'], 1):
    if i != 3: add('schumm-%d' % i, 'Музыкальный момент № %d, op. 94' % i, 'sb_mm', 'Музыкальные моменты, D. 780', i)
for i, n in enumerate(['часть I (Аллегро)', 'часть II (Анданте)', 'часть III (Аллегро вивачи)'], 1): add('schu_143_%d' % i, 'Соната ля минор, D. 784, ' + n, 'sb_784', 'Соната ля минор, D. 784', i, True)
for i in (1, 2, 3, 4): add('schubert_d935_%d' % i, 'Экспромт D. 935 № %d' % i, 'sb_935', 'Экспромты, D. 935', i)
add('schub_d960_2', 'Соната D. 960, часть II (Анданте)'); add('schub_d960_4', 'Соната D. 960, часть IV (Финал)')
# Шуман
add('scn15_7', 'Детские сцены: Грёзы'); 
for i, n in [(3, 'Жмурки'), (4, 'Просящий ребёнок'), (5, 'У камина'), (9, 'Верхом на палочке'), (10, 'Почти слишком серьёзно'), (11, 'Пугало'), (12, 'Засыпающий ребёнок'), (13, 'Поэт говорит')]: add('scn15_%d' % i, 'Детские сцены: ' + n, 'sch_kind', 'Детские сцены, op. 15', i)
add('scn15_1', 'Детские сцены: О чужих странах', 'sch_kind', 'Детские сцены, op. 15', 1)
for i in range(1, 9): add('scn16_%d' % i, 'Крейслериана № %d' % i, 'sch_kr', 'Крейслериана, op. 16', i)
add('scn68_12', 'Альбом для юношества: Knecht Ruprecht', 'sch_alb68', 'Альбом для юношества, op. 68', 0)
add('fruehlingsrauschen', 'Шум весны, op. 32 № 3')
# Чайковский
for i, (s, n) in enumerate([('mai', 'Май. Белые ночи'), ('juni', 'Июнь. Баркарола'), ('juli', 'Июль. Песнь косаря'), ('september', 'Сентябрь. Охота'), ('oktober', 'Октябрь. Осенняя песнь'), ('november', 'Ноябрь. На тройке'), ('maerz', 'Март. Песня жаворонка'), ('april', 'Апрель. Подснежник')]): add('ty_' + s, 'Времена года: ' + n, 'ty_seasons', 'Времена года, op. 37a', 0)
def main():
    c = json.load(open(CP, encoding='utf-8')); have = {s['id'] for s in c}
    rows = {os.path.splitext(os.path.basename(r['midi']))[0]: r for r in csv.DictReader(open(os.path.join(SRC, 'metadata.csv')))}
    added = 0; miss = []
    for stem, (title, g, gt, order, full) in R.items():
        r = rows.get(stem); i = 'pm_' + re.sub(r'[^a-z0-9_]', '_', stem.lower())
        if not r or not os.path.exists(os.path.join(SRC, r['midi'])): miss.append(stem); continue
        if i in have: continue
        if float(r['duration']) > 1000: continue
        shutil.copy(os.path.join(SRC, r['midi']), os.path.join(ROOT, 'midi', i + '.mid'))
        comp = COMP[r['composer']]
        e = dict(id=i, file=i + '.mid', title=title, composer=comp[0], country=comp[1], years=comp[2], factor=1.0, melody=1, bass=[2], pianista=False,
                 license='CC BY-SA 3.0 DE', source='piano-midi.de, Bernd Krüger (http://www.piano-midi.de), CC BY-SA 3.0 DE')
        if g: e.update(group='pm_' + g if not g.startswith(('b_', 'ch_', 'cl_', 'hy_', 'sb_', 'sch_', 'me_', 'gr_', 'ty_', 'mz_', 'br_', 'deb_', 'bor_', 'alb_', 'burg', 'waldstein', 'appass')) else g, groupTitle=gt, part=order, fullable=bool(full))
        c.append(e); added += 1
    json.dump(c, open(CP, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('добавлено', added, 'нет файла:', miss)
main()

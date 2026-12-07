"""Аллегро 1.6.0: список новых произведений (Mutopia Project).
Каждая строка: файл в папке загрузки | id | название | композитор | опции (melody/bass/split/factor через ;) | pianista.
Используется tools/import_mutopia.py — он копирует MIDI в midi/ и дописывает songs/catalog.json.
"""

COMPOSERS = {
    'bach': ('Иоганн Себастьян Бах', 'Германия', '1685–1750'),
    'beethoven': ('Людвиг ван Бетховен', 'Германия', '1770–1827'),
    'mozart': ('Вольфганг Амадей Моцарт', 'Австрия', '1756–1791'),
    'chopin': ('Фредерик Шопен', 'Польша', '1810–1849'),
    'schumann': ('Роберт Шуман', 'Германия', '1810–1856'),
    'schubert': ('Франц Шуберт', 'Австрия', '1797–1828'),
    'brahms': ('Иоганнес Брамс', 'Германия', '1833–1897'),
    'liszt': ('Ференц Лист', 'Венгрия', '1811–1886'),
    'tchaikovsky': ('Пётр Чайковский', 'Россия', '1840–1893'),
    'rach': ('Сергей Рахманинов', 'Россия', '1873–1943'),
    'scriabin': ('Александр Скрябин', 'Россия', '1872–1915'),
    'grieg': ('Эдвард Григ', 'Норвегия', '1843–1907'),
    'debussy': ('Клод Дебюсси', 'Франция', '1862–1918'),
    'satie': ('Эрик Сати', 'Франция', '1866–1925'),
    'burgm': ('Фридрих Бургмюллер', 'Германия', '1806–1874'),
    'joplin': ('Скотт Джоплин', 'США', '1868–1917'),
    'folk': ('Народная песня', 'Швеция', ''),
    'handel': ('Георг Фридрих Гендель', 'Германия', '1685–1759'),
    'scarlatti': ('Доменико Скарлатти', 'Италия', '1685–1757'),
    'rameau': ('Жан-Филипп Рамо', 'Франция', '1683–1764'),
    'haydn': ('Йозеф Гайдн', 'Австрия', '1732–1809'),
    'clementi': ('Муцио Клементи', 'Италия', '1752–1832'),
    'dussek': ('Ян Ладислав Дусик', 'Чехия', '1760–1812'),
    'kuhlau': ('Фридрих Кулау', 'Дания', '1786–1832'),
    'czerny': ('Карл Черни', 'Австрия', '1791–1857'),
    'mendelssohn': ('Феликс Мендельсон', 'Германия', '1809–1847'),
    'mussorgsky': ('Модест Мусоргский', 'Россия', '1839–1881'),
    'rimsky': ('Николай Римский-Корсаков', 'Россия', '1844–1908'),
    'alkan': ('Шарль-Валантен Алькан', 'Франция', '1813–1888'),
    'strauss': ('Иоганн Штраус (сын)', 'Австрия', '1825–1899'),
    'bizet': ('Жорж Бизе', 'Франция', '1838–1875'),
    'sousa': ('Джон Филип Соуза', 'США', '1854–1932'),
    'turpin': ('Том Тёрпин', 'США', '1873–1922'),
    'vivaldi': ('Антонио Вивальди', 'Италия', '1678–1741'),
    'verdi': ('Джузеппе Верди', 'Италия', '1813–1901'),
    'paganini': ('Никколо Паганини', 'Италия', '1782–1840'),
}

# существующие произведения, которые есть в Pianista
PIANISTA_OLD = ['elise', 'turca', 'nocturne92', 'minutewaltz', 'brahms15', 'mountainking', 'clairdelune',
                'arabesque1', 'rachprelude', 'k545', 'moonlight1', 'moment3']

ROWS = r'''
mid/75.mid|bach_anh114|Менуэт соль мажор, BWV Анх. 114|bach||p
mid/76.mid|bach_anh115|Менуэт соль минор, BWV Анх. 115|bach||
mid/77.mid|bach_anh116|Менуэт соль мажор, BWV Анх. 116|bach||
mid/74.mid|bach_anh113|Менуэт фа мажор, BWV Анх. 113|bach||
mid/1014.mid|bach_anh118|Менуэт си-бемоль мажор, BWV Анх. 118|bach||
mid/1612.mid|bach_anh120|Менуэт ля минор, BWV Анх. 120|bach||
mid/1016.mid|bach_pol119|Полонез соль минор, BWV Анх. 119|bach||
mid/1614.mid|bach_march127|Марш ми-бемоль мажор, BWV Анх. 127|bach||
mid/40.mid|bach_inv1|Инвенция № 1 до мажор|bach||
mid/58.mid|bach_inv2|Инвенция № 2 до минор|bach||
mid/70.mid|bach_inv3|Инвенция № 3 ре мажор|bach||
mid/67.mid|bach_inv4|Инвенция № 4 ре минор|bach||
mid/55.mid|bach_inv5|Инвенция № 5 ми-бемоль мажор|bach||
mid/159.mid|bach_inv6|Инвенция № 6 ми мажор|bach||
mid/73.mid|bach_inv7|Инвенция № 7 ми минор|bach||
mid/61.mid|bach_inv8|Инвенция № 8 фа мажор|bach||
mid/171.mid|bach_inv9|Инвенция № 9 фа минор|bach||
mid/62.mid|bach_inv10|Инвенция № 10 соль мажор|bach||
mid/71.mid|bach_inv11|Инвенция № 11 соль минор|bach||
mid/174.mid|bach_inv12|Инвенция № 12 ля мажор|bach||
mid/59.mid|bach_inv13|Инвенция № 13 ля минор|bach||p
mid/72.mid|bach_inv14|Инвенция № 14 си-бемоль мажор|bach||
mid/68.mid|bach_inv15|Инвенция № 15 си минор|bach||
mid/142.mid|bach_sin1|Симфония (трёхголосная инвенция) № 1|bach||
mid/550.mid|bach_wtc2p|Прелюдия до минор, ХТК I, BWV 847|bach||p
mid/1941.mid|bach_wtc2f|Фуга до минор, ХТК I, BWV 847|bach||p
mid/4.mid|bach_wtc1f|Фуга до мажор, ХТК I, BWV 846|bach||
mid/538.mid|bach_wtc6p|Прелюдия ре минор, ХТК I, BWV 851|bach||
mid/69.mid|bach_lp926|Маленькая прелюдия ре минор, BWV 926|bach||
mid/1826/piano-1.mid|bach_italian1|Итальянский концерт, часть I|bach||
mid/99/french-suite-5-gavotte.mid|bach_fr5gav|Французская сюита № 5: Гавот|bach||
mid/99/french-suite-5-bourree.mid|bach_fr5bour|Французская сюита № 5: Бурре|bach||
ens/1780.mid|bach_toccata|Токката и фуга ре минор, BWV 565|bach|melody=all;split=0|p
ens/242/bach-air-score.mid|bach_air|Ария из Оркестровой сюиты № 3|bach|melody=all;split=60|p
mid/1013.mid|bach_pol117|Полонез фа мажор, BWV Анх. 117а|bach||
mid/276/moonlight2.mid|moonlight2|Лунная соната, часть II|beethoven||
mid/299.mid|pathetique1|Патетическая соната, часть I|beethoven||p
mid/295.mid|pathetique2|Патетическая соната, часть II|beethoven||p
mid/296.mid|pathetique3|Патетическая соната, часть III (Рондо)|beethoven||p
mid/912.mid|b_son19_1|Соната № 19, часть I|beethoven||
mid/913.mid|b_son19_2|Соната № 19, часть II (Рондо)|beethoven||
mid/776.mid|b_son20_1|Соната № 20, часть I|beethoven||p
mid/777.mid|b_son20_2|Соната № 20, часть II (Менуэт)|beethoven||p
mid/955.mid|b_son25_1|Соната № 25 «Кукушка», часть I|beethoven||
mid/956.mid|b_son25_2|Соната № 25, часть II|beethoven||
mid/957.mid|b_son25_3|Соната № 25, часть III|beethoven||
mid/1211.mid|b_son1_1|Соната № 1, часть I|beethoven||
mid/2070.mid|b_son1_2|Соната № 1, часть II (Адажио)|beethoven||
mid/1276.mid|b_son1_3|Соната № 1, часть III (Менуэт)|beethoven||
mid/1277.mid|b_son1_4|Соната № 1, часть IV (Престиссимо)|beethoven||
mid/992.mid|b_son6_1|Соната № 6, часть I|beethoven||
mid/993.mid|b_son6_2|Соната № 6, часть II|beethoven||
mid/994.mid|b_son6_3|Соната № 6, часть III (Престо)|beethoven||
mid/778.mid|b_son5_1|Соната № 5, часть I|beethoven||
mid/779.mid|b_son5_3|Соната № 5, часть III (Престиссимо)|beethoven||
mid/1137.mid|b_son24_1|Соната № 24 «Тереза», часть I|beethoven||
mid/1161.mid|b_son24_2|Соната № 24, часть II|beethoven||
mid/1509.mid|tempest1|Соната № 17 «Буря», часть I|beethoven||p
ens/1510.mid|tempest2|Соната № 17 «Буря», часть II|beethoven||
mid/288.mid|appassionata2|Аппассионата, часть II|beethoven||
mid/904.mid|b_menuett82|Менуэт ми-бемоль мажор, WoO 82|beethoven||
mid/498.mid|b_rondo129|Ярость по поводу утерянного гроша (Рондо-каприччио)|beethoven||
mid/497.mid|b_sym5|Симфония № 5 (переложение для фортепиано)|beethoven||p
mid/939.mid|b_prelude55|Прелюдия фа минор, WoO 55|beethoven||
mid/1007.mid|k545_2|Соната до мажор K. 545, часть II|mozart||p
mid/1027.mid|k545_3|Соната до мажор K. 545, часть III|mozart||p
mid/614.mid|k331_tema|Соната K. 331: Тема с вариациями|mozart||
mid/615.mid|k331_v1|Соната K. 331: Вариация 1|mozart||
mid/616.mid|k331_v2|Соната K. 331: Вариация 2|mozart||
mid/617.mid|k331_v3|Соната K. 331: Вариация 3|mozart||
mid/618.mid|k331_v4|Соната K. 331: Вариация 4|mozart||
mid/620.mid|k331_v6|Соната K. 331: Вариация 6|mozart||
mid/2034.mid|m_fantasy397|Фантазия ре минор, K. 397|mozart||
mid/356.mid|k457_1|Соната до минор K. 457, часть I|mozart||
mid/1379.mid|k309_1|Соната до мажор K. 309, часть I|mozart||
mid/239.mid|m_gigue|Жига соль мажор, K. 574|mozart||
mid/446.mid|m_funebre|Траурный марш, K. 453a|mozart||
ens/2230/MozartWA-KV525-mov-01.mid|nachtmusik1|Маленькая ночная серенада, часть I|mozart|melody=all;split=60|p
ens/2230/MozartWA-KV525-mov-04.mid|nachtmusik4|Маленькая ночная серенада, часть IV|mozart|melody=all;split=60|p
ens/1380.mid|m_sym25|Симфония № 25, часть I|mozart|melody=all;split=60|p
mid/582.mid|ch_noct1|Ноктюрн си-бемоль минор, op. 9 № 1|chopin||
mid/1955.mid|ch_noct3|Ноктюрн си мажор, op. 9 № 3|chopin||
mid/486.mid|ch_noct8|Ноктюрн ре-бемоль мажор, op. 27 № 2|chopin||
mid/509.mid|ch_noct19|Ноктюрн ми минор, op. 72 № 1|chopin||
mid/511.mid|ch_waltz692|Вальс си минор, op. 69 № 2|chopin||p
mid/494.mid|ch_pr2|Прелюдия ля минор, op. 28 № 2|chopin||
mid/2159.mid|ch_pr3|Прелюдия соль мажор, op. 28 № 3|chopin||
mid/468.mid|ch_pr4|Прелюдия ми минор, op. 28 № 4|chopin||
mid/469.mid|ch_pr6|Прелюдия си минор, op. 28 № 6|chopin||
mid/2166.mid|ch_pr8|Прелюдия фа-диез минор, op. 28 № 8|chopin||p
mid/2168.mid|ch_pr9|Прелюдия ми мажор, op. 28 № 9|chopin||
mid/2173.mid|ch_pr12|Прелюдия соль-диез минор, op. 28 № 12|chopin||
mid/2174.mid|ch_pr13|Прелюдия фа-диез мажор, op. 28 № 13|chopin||
mid/471.mid|ch_pr15|Прелюдия «Капли дождя», op. 28 № 15|chopin||p
mid/2176.mid|ch_pr16|Прелюдия си-бемоль минор, op. 28 № 16|chopin||
mid/2191.mid|ch_pr18|Прелюдия фа минор, op. 28 № 18|chopin||
mid/2192.mid|ch_pr19|Прелюдия ми-бемоль мажор, op. 28 № 19|chopin||
mid/472.mid|ch_pr20|Прелюдия до минор, op. 28 № 20|chopin||
mid/2214.mid|ch_pr22|Прелюдия соль минор, op. 28 № 22|chopin||
mid/2220.mid|ch_pr23|Прелюдия фа мажор, op. 28 № 23|chopin||
mid/2221.mid|ch_pr24|Прелюдия ре минор, op. 28 № 24|chopin||
mid/1776.mid|ch_pr45|Прелюдия до-диез минор, op. 45|chopin|melody=1;split=60|
mid/914.mid|ch_et101|Этюд до мажор, op. 10 № 1|chopin||
mid/508.mid|ch_et102|Этюд ля минор, op. 10 № 2|chopin||
mid/926.mid|ch_et105|Этюд «На чёрных клавишах», op. 10 № 5|chopin||
mid/484.mid|ch_et109|Этюд фа минор, op. 10 № 9|chopin||
mid/743.mid|ch_et1012|Революционный этюд, op. 10 № 12|chopin||p
mid/489.mid|ch_et251|Этюд «Эолова арфа», op. 25 № 1|chopin||
mid/757.mid|ch_et252|Этюд фа минор, op. 25 № 2|chopin||
mid/1682.mid|ch_maz331|Мазурка соль-диез минор, op. 33 № 1|chopin||
mid/1687.mid|ch_maz61|Мазурка фа-диез минор, op. 6 № 1|chopin||
mid/1727.mid|ch_son2fin|Соната № 2, финал|chopin||
mid/1895.mid|ch_nouv1|Новый этюд фа минор|chopin||
mid/354.mid|sch_kind1|Детские сцены: О чужих странах и людях|schumann||
mid/355.mid|sch_kind2|Детские сцены: Курьёзная история|schumann||
mid/374.mid|sch_kind6|Детские сцены: Важное событие|schumann||
mid/647.mid|sch_alb1|Альбом для юношества: Мелодия|schumann||
mid/650.mid|sch_alb2|Альбом для юношества: Солдатский марш|schumann||
mid/651.mid|sch_alb3|Альбом для юношества: Песенка|schumann||
mid/782.mid|sch_alb4|Альбом для юношества: Хорал|schumann||
mid/653.mid|sch_alb5|Альбом для юношества: Пьеска|schumann||
mid/687.mid|sch_alb6|Альбом для юношества: Бедная сиротка|schumann||
mid/691.mid|sch_alb7|Альбом для юношества: Охотничья песенка|schumann||
mid/675.mid|sch_alb9|Альбом для юношества: Народная песенка|schumann||
mid/659.mid|sch_alb10|Альбом для юношества: Весёлый крестьянин|schumann||
mid/783.mid|sch_alb11|Альбом для юношества: Сицилийская песенка|schumann||
mid/784.mid|sch_alb12|Альбом для юношества: Дед Мороз|schumann||
mid/662.mid|sch_alb13|Альбом для юношества: Май, милый май|schumann||
mid/786.mid|sch_alb14|Альбом для юношества: Маленький этюд|schumann||
mid/676.mid|sch_alb16|Альбом для юношества: Первая утрата|schumann||
mid/663.mid|sch_alb18|Альбом для юношества: Песня жнецов|schumann||
mid/688.mid|sch_alb36|Альбом для юношества: Песня итальянских моряков|schumann||
mid/314.mid|sch_romance|Романс фа-диез мажор, op. 28 № 2|schumann|melody=1;bass=3|
mid/1551.mid|sb_impr2|Экспромт ми-бемоль мажор, op. 90 № 2|schubert||p
mid/1193.mid|sb_impr3|Экспромт соль-бемоль мажор, op. 90 № 3|schubert|melody=2;bass=3|
ens/1192.mid|sb_impr1|Экспромт до минор, op. 90 № 1|schubert||
ens/1552.mid|sb_impr4|Экспромт ля-бемоль мажор, op. 90 № 4|schubert||
mid/758.mid|sb_hung|Венгерская мелодия, D. 817|schubert||
mid/1545.mid|sb_march1|Военный марш № 1|schubert|melody=1;bass=2|p
ens/1030.mid|sb_erlkonig|Лесной царь|schubert|melody=all;split=0|p
mid/535.mid|br_int1182|Интермеццо ля мажор, op. 118 № 2|brahms||
mid/2164.mid|br_waltz10|Вальс № 10, op. 39|brahms||
mid/1654.mid|li_cons1|Утешение № 1|liszt||
mid/1650.mid|li_cons4|Утешение № 4|liszt||
mid/1171.mid|tch_jan|Времена года: Январь. У камелька|tchaikovsky||
mid/1398.mid|tch_feb|Времена года: Февраль. Масленица|tchaikovsky||
mid/803.mid|tch_aug|Времена года: Август. Жатва|tchaikovsky||
mid/2032.mid|tch_prayer|Утренняя молитва|tchaikovsky||
mid/896.mid|tch_napol|Неаполитанский танец из «Лебединого озера»|tchaikovsky|melody=all;split=60|p
mid/1958.mid|ra_23_1|Прелюдия фа-диез минор, op. 23 № 1|rach||
mid/1960.mid|ra_23_2|Прелюдия си-бемоль мажор, op. 23 № 2|rach||
mid/1993.mid|ra_23_4|Прелюдия ре мажор, op. 23 № 4|rach||
mid/2001.mid|ra_23_5|Прелюдия соль минор, op. 23 № 5|rach||p
mid/1996.mid|ra_23_6|Прелюдия ми-бемоль мажор, op. 23 № 6|rach||p
mid/2058.mid|ra_23_10|Прелюдия соль-бемоль мажор, op. 23 № 10|rach||
mid/1779.mid|scr_11|Прелюдия, op. 11|scriabin||
mid/445.mid|scr_59|Прелюдия, op. 59 № 2|scriabin||
mid/759.mid|scr_16_1|Прелюдия, op. 16 № 1|scriabin||
mid/760.mid|scr_16_2|Прелюдия, op. 16 № 2|scriabin||
mid/761.mid|scr_16_3|Прелюдия, op. 16 № 3|scriabin||
mid/762.mid|scr_16_4|Прелюдия, op. 16 № 4|scriabin||
mid/246.mid|gr_ase|Смерть Озе|grieg|melody=1;bass=2|
mid/2014.mid|gr_dwarfs|Шествие гномов|grieg||p
mid/781.mid|gr_wedding|Свадебный день в Трольхаугене|grieg||
mid/2194.mid|gr_album|Листок из альбома ми минор|grieg||
mid/1628.mid|gr_lualat|Песня горца|grieg||
mid/1994.mid|deb_arab2|Арабеска № 2|debussy||
mid/2002.mid|deb_prel4|Звуки и запахи реют в вечернем воздухе|debussy||
mid/38.mid|gymno2|Гимнопедия № 2|satie||
mid/39.mid|gymno3|Гимнопедия № 3|satie||
mid/2130.mid|gnossienne2|Гносьенна № 2|satie||
mid/2131.mid|gnossienne3|Гносьенна № 3|satie||
mid/2022.mid|sat_danse|Тощий танец|satie||
mid/2024.mid|sat_tyrol|Турецкая тирольская|satie||
mid/202.mid|bu_candeur|Искренность|burgm||
mid/218.mid|bu_pastorale|Пастораль|burgm||
mid/219.mid|bu_reunion|Маленькое собрание|burgm||
mid/220.mid|bu_chasse|Охота|burgm||
mid/221.mid|bu_fleur|Нежный цветок|burgm||
mid/223.mid|bu_adieu|Прощание|burgm||
mid/224.mid|bu_consol|Утешение|burgm||
mid/225.mid|bu_styrienne|Штирийский танец|burgm||
mid/227.mid|bu_ballade|Баллада|burgm||
mid/1540.mid|jo_elite|Элитные синкопы|joplin||
mid/1541.mid|jo_something|Что-то происходит|joplin||
mid/1543.mid|jo_wallst|Регтайм Уолл-стрит|joplin||
mid/1899.mid|jo_pineapple|Ананасовый регтайм|joplin||
mid/275.mid|jo_search|Регтайм прожектора|joplin||
mid/335.mid|jo_peach|Регтайм Персик|joplin||
mid/352.mid|jo_easy|Лёгкие победители|joplin||
mid/463.mid|jo_bethena|Бетина, вальс|joplin||
mid/465.mid|jo_sunflower|Подсолнух|joplin||
mid/467.mid|jo_sugar|Сахарный тростник|joplin||
mid/482.mid|jo_solace|Утешение|joplin||
mid/496.mid|jo_eugenia|Евгения|joplin||
mid/820.mid|sw_folk2|Шведский народный танец № 2|folk||
mid/825.mid|sw_folk33|Шведский народный танец № 33|folk||
mid/832.mid|sw_folk215|Шведский народный танец (часть II, № 15)|folk||
mid/870.mid|sw_folk312|Шведский народный танец (часть III, № 12)|folk||
mid/151.mid|ha_gavotte|Гавот|handel||
mid/161.mid|ha_menuet|Менуэт|handel||
mid/165.mid|ha_air|Ария|handel||
mid/166.mid|ha_allemande|Аллеманда|handel||
mid/152.mid|ha_toccata|Токката|handel||
mid/169.mid|ha_sonatina|Сонатина|handel||
ens/1864.mid|ha_fireworks|Музыка фейерверка: Ликование|handel|melody=all;split=60|p
mid/139.mid|sc_c|Соната до мажор|scarlatti||
mid/141.mid|sc_k11|Соната до минор, K. 11|scarlatti||
mid/2088.mid|sc_k491|Соната ре мажор, K. 491|scarlatti||
mid/2104.mid|sc_k455|Соната соль мажор, K. 455|scarlatti||
mid/407.mid|ra_sauvages|Дикари|rameau||
mid/414.mid|ra_plaintes|Нежные жалобы|rameau||
mid/487.mid|ra_tambourin|Тамбурин|rameau||
mid/185.mid|hy_27_1|Соната соль мажор, Hob. XVI:27, часть I|haydn||
mid/186.mid|hy_27_2|Соната соль мажор, Hob. XVI:27, Менуэт|haydn||
mid/187.mid|hy_27_3|Соната соль мажор, Hob. XVI:27, Престо|haydn||
mid/210.mid|hy_28_1|Соната ми-бемоль мажор, Hob. XVI:28, часть I|haydn||
mid/212.mid|hy_28_3|Соната ми-бемоль мажор, Hob. XVI:28, Престо|haydn||
mid/804/sonatina-1.mid|cl_36_1_1|Сонатина до мажор, op. 36 № 1, часть I|clementi||
mid/804/sonatina-1-1.mid|cl_36_1_2|Сонатина до мажор, op. 36 № 1, часть II|clementi||
mid/804/sonatina-1-2.mid|cl_36_1_3|Сонатина до мажор, op. 36 № 1, часть III|clementi||
mid/1938/clementi-op42-les18-ah-vous-dirai-je.mid|cl_ahvous|«Ах, скажу я вам, мама»|clementi||
mid/1938/clementi-op42-les29-rameau-tambourin.mid|cl_tamb|Тамбурин (по Рамо)|clementi||
mid/1605/Dussek_Op46_1.mid|du_46_1|Лёгкая соната № 1|dussek||
mid/1607/Dussek_Op46_2-1.mid|du_46_2|Лёгкая соната № 2|dussek||
mid/1609/Dussek_Op46_4-1.mid|du_46_4|Лёгкая соната № 4|dussek||
mid/1610/Dussek_Op46_5-1.mid|du_46_5|Лёгкая соната № 5|dussek||
mid/232.mid|ku_20_1|Сонатина op. 20 № 1, Аллегро|kuhlau||
mid/233.mid|ku_20_2|Сонатина op. 20 № 1, Анданте|kuhlau||
mid/234.mid|ku_20_3|Сонатина op. 20 № 1, Рондо|kuhlau||
mid/2146.mid|cz_840_1|Мелодический этюд № 1, op. 840|czerny||
mid/2148.mid|cz_840_3|Мелодический этюд № 3, op. 840|czerny||
mid/2149.mid|cz_840_4|Мелодический этюд № 4, op. 840|czerny||
mid/2177.mid|cz_840_10|Мелодический этюд № 10, op. 840|czerny||
mid/1679.mid|me_gondola196|Песня без слов «Венецианская гондола», op. 19 № 6|mendelssohn||p
mid/1741.mid|me_gondola306|Песня без слов «Венецианская гондола», op. 30 № 6|mendelssohn||
mid/1744.mid|me_851|Песня без слов, op. 85 № 1|mendelssohn||
mid/589.mid|me_1023|Песня без слов, op. 102 № 3|mendelssohn||
mid/592.mid|me_535|Песня без слов «Народная песня», op. 53 № 5|mendelssohn||
ens/2198.mid|me_wedding|Свадебный марш|mendelssohn|melody=all;split=0|p
mid/475/promenade-1.mid|mu_prom|Картинки с выставки: Прогулка|mussorgsky||
mid/475/gnomus.mid|mu_gnomus|Картинки с выставки: Гном|mussorgsky||
mid/475/il-vecchio-castello.mid|mu_castle|Картинки с выставки: Старый замок|mussorgsky||
mid/475/tuileries.mid|mu_tuileries|Картинки с выставки: Тюильрийский сад|mussorgsky||
mid/475/bydlo.mid|mu_bydlo|Картинки с выставки: Быдло|mussorgsky||
mid/475/ballet.mid|mu_chicks|Картинки с выставки: Балет невылупившихся птенцов|mussorgsky||
mid/475/limoges.mid|mu_limoges|Картинки с выставки: Лиможский рынок|mussorgsky||
mid/475/baba.mid|mu_baba|Картинки с выставки: Избушка на курьих ножках|mussorgsky||
mid/475/great-gate.mid|mu_gate|Картинки с выставки: Богатырские ворота|mussorgsky|melody=1;bass=2|
mid/1382.mid|ri_impromptu|Экспромт, op. 11 № 1|rimsky||
mid/1530.mid|ri_scherzino|Скерцино, op. 11 № 3|rimsky||
mid/1600.mid|ri_etude|Этюд, op. 11 № 4|rimsky||
mid/1271.mid|ri_fugue|Фуга на тему B-A-C-H|rimsky||
mid/1731.mid|al_prel1|Прелюдия, op. 31 № 1|alkan||
mid/2163.mid|al_toccatina|Токкатина, op. 75|alkan||
mid/519.mid|st_danube|На прекрасном голубом Дунае (тема)|strauss||
mid/610.mid|st_thunder|Гром и молния, полька|strauss||
mid/635.mid|bi_carmen|Кармен: Увертюра|bizet||p
mid/649.mid|bi_entracte|Антракт|bizet||
mid/1321.mid|so_washington|Вашингтон пост|sousa||
mid/626.mid|so_stars|Звёзды и полосы навсегда|sousa||
mid/625.mid|so_liberty|Колокол свободы|sousa||
mid/600.mid|so_capitan|Эль Капитан|sousa||
mid/369.mid|tu_stlouis|Регтайм Сент-Луис|turpin||
mid/443.mid|tu_harlem|Гарлемский регтайм|turpin||
ens/301/spring-score.mid|vi_spring|Времена года: Весна, часть I|vivaldi|melody=all;split=60|p
ens/336/summer-score-2.mid|vi_summer|Времена года: Лето, часть III|vivaldi|melody=all;split=60|p
ens/350/autumn-score.mid|vi_autumn|Времена года: Осень, часть I|vivaldi|melody=all;split=60|p
ens/351/winter-score.mid|vi_winter|Времена года: Зима, часть I|vivaldi|melody=all;split=60|p
mid/1215.mid|ve_brindisi|Застольная из «Травиаты»|verdi||p
ens/2000.mid|pa_caprice24|Каприс № 24|paganini|melody=all;split=0|p
'''

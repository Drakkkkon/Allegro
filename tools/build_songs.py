"""Аллегро: собирает папку songs/ из MIDI (Mutopia Project, общественное достояние).

songs/catalog.json — источники (MIDI, название, композитор, темп). Каждое произведение собирается в
songs/<id>.json, а songs/index.json — список для меню игры. Новое произведение: tools/add_song.py.

Для каждого произведения:
  music  — все ноты обеих рук [время, длительность, midi, громкость] — их играет встроенное пианино;
  easy / hard — карты клавиш, построенные по мелодии (верхний голос правой руки):
    [время, дорожка 0..6, тип (0 тап, 1 долгая, 2 свайп), длительность долгой].
    Двойная клавиша — две записи с одинаковым временем.

Запуск: python3 tools/build_songs.py  (нужен пакет mido)
"""
import json, os, sys
import mido

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEAD = 3.0          # секунды тишины в начале, чтобы первые клавиши успели долететь

CATALOG = os.path.join(ROOT, 'songs', 'catalog.json')   # список произведений-источников (правится add_song.py)

MODES = {
    # мин. промежуток между клавишами мелодии, мин. длительность долгой, заполнение пауз (порог, шаг),
    # двойные (мин. промежуток или None), свайпы (мин. промежуток)
    'easy': dict(gap=0.36, hold=2.0, fill=(2.2, 0.85), double=None, swipe=11.0),
    'hard': dict(gap=0.12, hold=1.1, fill=(1.0, 0.42), double=0.9, swipe=5.0),
}


def read_notes(path, factor):
    """Ноты каждой дорожки MIDI: список (начало, длительность, midi, громкость) в секундах."""
    m = mido.MidiFile(path)
    tempo_map = []                                   # (тик, темп)
    for tr in m.tracks:
        tick = 0
        for x in tr:
            tick += x.time
            if x.type == 'set_tempo':
                tempo_map.append((tick, x.tempo))
    tempo_map.sort()
    if not tempo_map or tempo_map[0][0] != 0:
        tempo_map.insert(0, (0, 500000))

    def sec(tick):
        s, last_t, last_tempo = 0.0, 0, tempo_map[0][1]
        for t, tp in tempo_map[1:]:
            if t >= tick:
                break
            s += (t - last_t) * last_tempo / 1e6 / m.ticks_per_beat
            last_t, last_tempo = t, tp
        s += (tick - last_t) * last_tempo / 1e6 / m.ticks_per_beat
        return s / factor

    tracks = []
    for tr in m.tracks:
        tick, on, out = 0, {}, []
        for x in tr:
            tick += x.time
            if x.type == 'note_on' and x.velocity > 0:
                on.setdefault(x.note, []).append((tick, x.velocity))
            elif x.type in ('note_off', 'note_on') and x.note in on and on[x.note]:
                t0, v = on[x.note].pop(0)
                a, b = sec(t0), sec(tick)
                out.append((a, max(0.05, b - a), x.note, v))
        out.sort()
        tracks.append(out)
    beat = tempo_map[0][1] / 1e6 / factor
    return tracks, beat


def skyline(notes, top=True):
    """Один голос: на каждое начало берём верхнюю (или нижнюю) ноту."""
    groups = []
    for n in notes:
        if groups and n[0] - groups[-1][0][0] < 0.03:
            groups[-1].append(n)
        else:
            groups.append([n])
    return [(max if top else min)(g, key=lambda n: n[2]) for g in groups]


def contour_lanes(seq, start=3):
    """Дорожки по движению мелодии: выше нота — правее, ниже — левее; повтор — та же дорожка."""
    lanes, cur, prev = [], start, None
    for n in seq:
        if prev is not None:
            d = n[2] - prev
            if d:
                s = (1 if d > 0 else -1) * min(3, max(1, round(abs(d) / 2.5)))
                nxt = cur + s
                if nxt < 0 or nxt > 6:
                    nxt = cur - s
                cur = max(0, min(6, nxt))
        lanes.append(cur)
        prev = n[2]
    return lanes


def build_chart(mel, bass, beat, mode):
    cfg = dict(MODES[mode])
    cfg['hold'] = max(0.6, cfg['hold'] * beat)   # долгая — не короче стольких долей
    # 1) прореживаем мелодию
    kept = []
    for n in mel:
        if not kept or n[0] - kept[-1][0] >= cfg['gap']:
            kept.append(n)
    # 2) заполняем длинные паузы ритмом левой руки (нижний голос)
    thr, step = cfg['fill']
    fills, bsky = [], skyline(bass, top=False)
    times = [n[0] for n in kept]
    for i in range(len(times) + 1):
        a = times[i - 1] + 0.3 if i > 0 else -1
        b = times[i] - 0.3 if i < len(times) else 1e9
        if b - a < thr:
            continue
        last = -1e9
        for n in bsky:
            if a < n[0] < b and n[0] - last >= step:
                fills.append(n)
                last = n[0]
    seq = sorted([(n, 'm') for n in kept] + [(n, 'f') for n in fills], key=lambda x: x[0][0])
    lanes = contour_lanes([x[0] for x in seq])

    chart, hold_until = [], [-1.0] * 7
    last_double, last_swipe, prev_t = -1e9, -1e9, -1e9
    for i, ((n, kind), lane) in enumerate(zip(seq, lanes)):
        t = n[0]
        nxt_t = seq[i + 1][0][0] if i + 1 < len(seq) else 1e9
        # не ставим клавишу на дорожку, где ещё держится долгая
        if hold_until[lane] > t - 0.05:
            for dl in (1, -1, 2, -2, 3, -3):
                if 0 <= lane + dl <= 6 and hold_until[lane + dl] <= t - 0.05:
                    lane += dl
                    break
        typ, dur = 0, 0.0
        if kind == 'm' and n[1] >= cfg['hold'] and nxt_t - t >= cfg['hold']:
            typ, dur = 1, round(min(n[1], nxt_t - t - 0.12), 3)
        rest_before = t - prev_t
        phrase = rest_before >= 0.8 or i == len(seq) - 1 or t - last_swipe >= 2 * cfg['swipe']
        if typ == 0 and phrase and rest_before >= 0.2 and nxt_t - t >= 0.2 and t - last_swipe >= cfg['swipe']:
            typ, last_swipe = 2, t
        chart.append([round(t + LEAD, 3), lane, typ, dur])
        if typ == 1:
            hold_until[lane] = t + dur
        # двойная: сильная доля — бас звучит вместе с мелодией и тянется не меньше доли
        if cfg['double'] and kind == 'm' and typ != 2 and t - last_double >= cfg['double'] \
                and rest_before >= 0.15 and nxt_t - t >= 0.15:
            bn = [b for b in bass if abs(b[0] - t) < 0.03]
            if bn:
                other = 6 - lane if abs(6 - lane - lane) >= 2 else (lane + 3 if lane <= 3 else lane - 3)
                if hold_until[other] <= t - 0.05:
                    d2 = 0.0
                    t2 = 0
                    if typ == 1 and bn[0][1] >= cfg['hold']:
                        t2, d2 = 1, round(min(dur, bn[0][1]), 3)
                    chart.append([round(t + LEAD, 3), other, t2, d2])
                    if t2 == 1:
                        hold_until[other] = t + d2
                    last_double = t
        prev_t = t + (dur if typ == 1 else 0)
    # сложный: где мелодия редкая (и пока тянутся долгие), добавляем ритм левой руки на дальних дорожках
    if mode == 'hard':
        import bisect
        busy = sorted(c[0] for c in chart)
        lane_at = {c[0]: c[1] for c in chart}
        side = 0
        for n in skyline(bass, top=False):
            tt = round(n[0] + LEAD, 3)
            i0 = bisect.bisect_left(busy, tt - 0.3)
            if i0 < len(busy) and busy[i0] <= tt + 0.3:
                continue
            if bisect.bisect_right(busy, tt + 1.0) - bisect.bisect_left(busy, tt - 1.0) >= 3:
                continue
            k = bisect.bisect_left(busy, tt)
            near = [lane_at[busy[x]] for x in (k - 1, k) if 0 <= x < len(busy)]
            holds = [c[1] for c in chart if c[2] == 1 and c[0] <= tt <= c[0] + c[3] + 0.05]
            opts = [l for l in range(7) if all(abs(l - q) >= 2 for q in near + holds)] or [0, 6]
            l = opts[0] if side == 0 else opts[-1]
            side ^= 1
            chart.append([tt, l, 0, 0.0])
            bisect.insort(busy, tt)
            lane_at[tt] = l
    chart.sort(key=lambda c: (c[0], c[1]))
    return chart


def build_one(s):
    tracks, beat = read_notes(os.path.join(ROOT, 'midi', s['file']), s.get('factor', 1.0))
    mel_i = s.get('melody', 1 if len(tracks) > 1 else 0)
    bass_i = s.get('bass', 2 if len(tracks) > 2 else mel_i)
    split = s.get('split')            # нижняя граница мелодии (midi): ниже — аккомпанемент правой руки
    mel_src = [n for n in tracks[mel_i] if split is None or n[2] >= split]
    acc = [n for n in tracks[mel_i] if split is not None and n[2] < split]
    mel = skyline(mel_src)
    bass = sorted(tracks[bass_i] + acc if bass_i != mel_i else acc or tracks[bass_i])
    music = sorted([[round(n[0] + LEAD, 3), round(n[1], 3), n[2], n[3]] for tr in tracks for n in tr])
    end = max(n[0] + n[1] for n in music) + 2.0
    item = dict(id=s['id'], title=s['title'], composer=s['composer'], duration=round(end, 1), music=music)
    for mode in MODES:
        item[mode] = build_chart(mel, bass, beat, mode)
    print(s['id'], 'длина %.0f c' % end, 'нот музыки', len(music), 'простой', len(item['easy']),
          'сложный', len(item['hard']), 'долгих', sum(1 for c in item['hard'] if c[2] == 1),
          'свайпов', sum(1 for c in item['hard'] if c[2] == 2), file=sys.stderr)
    return item


def main():
    with open(CATALOG, encoding='utf-8') as f:
        catalog = json.load(f)
    index = []
    for s in catalog:
        item = build_one(s)
        with open(os.path.join(ROOT, 'songs', s['id'] + '.json'), 'w', encoding='utf-8') as f:
            json.dump(item, f, ensure_ascii=False, separators=(',', ':'))
        index.append(dict(id=item['id'], title=item['title'], composer=item['composer'], duration=item['duration'],
                          easy=len(item['easy']), hard=len(item['hard'])))
    with open(os.path.join(ROOT, 'songs', 'index.json'), 'w', encoding='utf-8') as f:
        json.dump(index, f, ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()

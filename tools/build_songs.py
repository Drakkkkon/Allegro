"""Аллегро: собирает папку songs/ из MIDI (Mutopia Project и др., общественное достояние).

songs/catalog.json — источники (MIDI, название, композитор, страна, темп). Каждое произведение собирается в
songs/<id>.json, а songs/index.json — каталог для меню игры. Новое произведение: tools/add_song.py.

Для каждого произведения:
  music  — все ноты [время, длительность, midi, громкость] — их играет встроенное пианино;
  easy / hard — карты клавиш [время, дорожка 0..6, тип, длительность долгой]:
    тип 0 — касание, 1 — долгая, 2 — глиссандо (цепочка светящихся клавиш, по ним ведут пальцем).
    Двойная клавиша — две записи с одинаковым временем.

Правила раскладки (по образцу Pianista):
  * клавиши — это ноты фортепианной партии: выше нота — правее клавиша (в пределах фразы, на всю ширину);
  * быстрые гаммы и пассажи превращаются в глиссандо-цепочки;
  * «Простой»: без аккордов, трудный ритм заменяется долгими клавишами и глиссандо;
  * «Сложный»: вся мелодия, аккорды, вторая рука (аккомпанемент) вступает после вступления и нарастает;
  * рисунок: левая и правая рука на разных сторонах, раскачка, зеркальные пары, без длинных одинаковых лесенок.

Запуск: python3 tools/build_songs.py [id ...]  (нужен пакет mido)
"""
import bisect, json, os, sys
import mido

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEAD = 3.0
CATALOG = os.path.join(ROOT, 'songs', 'catalog.json')
L = 7


def read_notes(path, factor):
    m = mido.MidiFile(path)
    tempo_map = []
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
    # средняя доля по всем темпам (взвешенно)
    beat = tempo_map[0][1] / 1e6 / factor
    return tracks, beat


def groups_of(notes, eps=0.03):
    g = []
    for n in notes:
        if g and n[0] - g[-1][0][0] < eps:
            g[-1].append(n)
        else:
            g.append([n])
    return g


def skyline(notes, top=True):
    return [(max if top else min)(g, key=lambda n: n[2]) for g in groups_of(notes)]


def local_lane(seq, i, lo_lane, hi_lane, win=2.2):
    """Дорожка по высоте ноты относительно соседних нот фразы (±win секунд)."""
    t, p = seq[i][0], seq[i][2]
    a = bisect.bisect_left(seq, (t - win,))
    b = bisect.bisect_right(seq, (t + win, 1e9))
    ps = [n[2] for n in seq[a:b]] or [p]
    lo, hi = min(ps), max(ps)
    if hi - lo < 9:
        mid = (hi + lo) / 2
        lo, hi = mid - 4.5, mid + 4.5
    x = (p - lo) / (hi - lo)
    return int(round(lo_lane + x * (hi_lane - lo_lane)))


class Chart:
    def __init__(self):
        self.notes = []                   # [t, lane, type, dur]
        self.iv = [[] for _ in range(L)]  # по дорожкам: отсортированные (начало, конец)

    def free(self, lane, t, gap=0.11):
        if not 0 <= lane < L:
            return False
        iv = self.iv[lane]
        k = bisect.bisect_left(iv, (t - 30,))
        for a, b in iv[max(0, k - 1):]:
            if a > t + gap:
                break
            if a - gap < t < b + gap:
                return False
        return True

    def place(self, t, lane, typ=0, dur=0.0, gap=0.11):
        """Ставит клавишу; если дорожка занята — на ближайшую свободную."""
        if not self.free(lane, t, gap) or (typ == 1 and not all(self.free(lane, x, gap) for x in (t + dur / 2, t + dur))):
            for d in (1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6):
                if self.free(lane + d, t, gap) and (typ != 1 or self.free(lane + d, t + dur, gap)):
                    lane += d
                    break
            else:
                return None
        self.notes.append([round(t + LEAD, 3), lane, typ, round(dur, 3)])
        bisect.insort(self.iv[lane], (t, t + (dur if typ == 1 else 0)))
        return lane


def find_runs(mel, max_ioi, min_len, max_step=4):
    """Пассажи: подряд идущие быстрые ноты, движущиеся в одну сторону небольшими шагами."""
    runs, i = [], 0
    while i < len(mel) - 1:
        j, d = i, 0
        while j + 1 < len(mel):
            ioi = mel[j + 1][0] - mel[j][0]
            step = mel[j + 1][2] - mel[j][2]
            sg = (step > 0) - (step < 0)
            if ioi > max_ioi or sg == 0 or abs(step) > max_step or (d and sg != d):
                break
            d = sg
            j += 1
        if j - i + 1 >= min_len:
            runs.append((i, j, d))
            i = j + 1
        else:
            i += 1
    return runs


def build_chart(mel, mel_chords, acc, beat, mode, gap=None):
    hard = mode == 'hard'
    gap = gap or (0.1 if hard else 0.3)
    ch = Chart()
    hold_min = max(0.55, (0.9 if hard else 1.15) * beat)
    # --- 1. пассажи → глиссандо
    runs = find_runs(mel, 0.16 if hard else 0.22, 5 if hard else 4)
    in_run = {}
    for (a, b, d) in runs:
        for k in range(a, b + 1):
            in_run[k] = (a, b, d)
    # --- 2. мелодия
    lo_lane, hi_lane = 0, 6
    same_run = 0
    prev_lane, prev_p, prev_t, stair = 3, None, -1e9, 0
    last_kept = -1e9
    last_double = -1e9
    idx_mel = 0
    i = 0
    mel_events = []           # (t, lane) для расстановки второй руки
    while i < len(mel):
        n = mel[i]
        t, dur, p = n[0], n[1], n[2]
        if i in in_run and in_run[i][0] == i:
            a, b, d = in_run[i]
            seq = mel[a:b + 1]
            step = 1 if not hard and len(seq) > 6 else 1
            # редкие точки, если очень быстро
            pts, lt = [], -1e9
            for q in seq:
                if q[0] - lt >= (0.075 if hard else 0.11):
                    pts.append(q)
                    lt = q[0]
            if t - last_kept < 0.12:
                pts = pts[1:]
            lane = local_lane(mel, a, lo_lane, hi_lane)
            # цепочка должна поместиться: начинаем так, чтобы хватило дорожек в сторону движения
            span = min(len(pts) - 1, L - 1)
            lane = max(0, min(L - 1 - span, lane)) if d > 0 else min(L - 1, max(span, lane))
            dd = d
            for q in pts:
                ch.place(q[0], lane, 2, 0, gap=0.06)
                mel_events.append((q[0], lane))
                nl = lane + dd * step
                if not 0 <= nl < L:
                    dd = -dd
                    nl = lane + dd * step
                lane = nl
            prev_lane, prev_p, last_kept = lane - dd, seq[-1][2], seq[-1][0]
            stair = 0
            i = b + 1
            idx_mel += len(pts)
            continue
        if t - last_kept < gap:
            i += 1
            continue
        # трель (две ноты попеременно, быстро) — берём каждую вторую
        if i >= 2 and p == mel[i - 2][2] != mel[i - 1][2] and t - last_kept < 0.2:
            i += 1
            continue
        # «Простой»: трудный ритм (кучка быстрых нот) — одна долгая клавиша
        nxt = mel[i + 1][0] if i + 1 < len(mel) else 1e9
        typ, hdur = 0, 0.0
        if not hard:
            j = i
            while j + 1 < len(mel) and mel[j + 1][0] - mel[j][0] < 0.3 and (j + 1) not in in_run \
                    and j - i < 4 and mel[j + 1][0] - t < 0.9:
                j += 1
            if j - i >= 2:
                end = mel[j][0] + mel[j][1]
                typ, hdur = 1, max(0.5, end - t - 0.05)
                nxt = mel[j + 1][0] if j + 1 < len(mel) else 1e9
                hdur = min(hdur, nxt - t - 0.15)
                i_next = j + 1
            else:
                i_next = i + 1
        else:
            i_next = i + 1
        if typ == 0 and dur >= hold_min and nxt - t >= hold_min:
            typ, hdur = 1, min(dur, nxt - t - 0.1)
        if typ == 1 and hdur < 0.4:
            typ, hdur = 0, 0.0
        # дорожка: высота внутри фразы, без «пулемёта» на одной дорожке и без длинных лесенок
        lane = local_lane(mel, i, lo_lane, hi_lane)
        if prev_p is not None:
            dp = p - prev_p
            if dp == 0:
                same_run += 1
                # повтор ноты: медленно — та же дорожка (не больше 2 раз), быстро — чередование соседних
                if t - prev_t >= 0.24 and same_run < 2:
                    lane = prev_lane
                else:
                    lane = prev_lane + (1 if same_run % 2 else -1)
                    if not 0 <= lane < L:
                        lane = prev_lane - (1 if same_run % 2 else -1)
                    same_run = 0 if t - prev_t >= 0.24 else same_run
            elif lane == prev_lane:
                same_run = 0
                lane = prev_lane + (1 if dp > 0 else -1)
            elif (lane - prev_lane) * dp < 0:              # направление по высоте сохраняем
                lane = prev_lane + (1 if dp > 0 else -1)
            ds = lane - prev_lane
            stair = stair + 1 if abs(ds) == 1 and t - prev_t < 0.35 else 0
            if stair >= 4:                                  # длинная лесенка → прыжок-зигзаг
                lane = prev_lane + (2 if ds < 0 else -2)
                stair = 0
        lane = max(0, min(L - 1, lane))
        placed = ch.place(t, lane, typ, hdur)
        if placed is None:
            i = i_next
            continue
        lane = placed
        mel_events.append((t, lane))
        # аккорд в мелодии (октава, терция) → двойная клавиша рядом (только «Сложный»)
        if hard and t - last_double >= 0.6 and mel_chords.get(round(t, 2)):
            other_p = mel_chords[round(t, 2)]
            off = 3 if p - other_p >= 7 else 2
            l2 = lane - off if lane - off >= 0 else lane + off
            if ch.place(t, l2, typ if typ == 1 else 0, hdur if typ == 1 else 0) is not None:
                last_double = t
        prev_lane, prev_p, prev_t, last_kept = lane, p, t, t + (hdur if typ == 1 else 0) * 0.0
        if typ == 1:
            last_kept = t
        idx_mel += 1
        i = i_next

    # --- 3. вторая рука («Сложный»): вступает после ~24 нот мелодии и нарастает
    if hard and acc:
        ch.notes.sort()
        times = [c[0] - LEAD for c in ch.notes]
        t0 = times[0] if times else 0
        start_t = min(times[min(24, len(times) - 1)], t0 + 12) if times else 0
        full_t = min(times[min(70, len(times) - 1)], start_t + 25) if times else 0
        ev_t = [e[0] for e in mel_events]
        runs_t = [(mel[a][0] - 0.1, mel[b][0] + 0.15) for a, b, _ in runs]
        bsky = skyline(acc, top=False)
        prev_acc_lane, prev_acc_t, rock = None, -1e9, 0
        acc_seq = [(n[0], n[1], n[2], n[3]) for n in bsky]
        for k, n in enumerate(acc_seq):
            t = n[0]
            if t < start_t:
                continue
            ramp = min(1.0, (t - start_t) / max(1.0, full_t - start_t))
            if any(a <= t <= b for a, b in runs_t):
                continue
            # плотность: не больше 7 клавиш в секунду рядом
            c_lo = bisect.bisect_left(times, t - 0.5)
            c_hi = bisect.bisect_right(times, t + 0.5)
            if c_hi - c_lo >= 7:
                continue
            # совпадает с мелодией → двойная (не чаще, чем через 0.5 c), иначе — заполнение паузы
            j = bisect.bisect_left(ev_t, t - 0.03)
            together = j < len(ev_t) and abs(ev_t[j] - t) < 0.03
            near_mel = [ev_t[x] for x in (j - 1, j, j + 1) if 0 <= x < len(ev_t) and abs(ev_t[x] - t) < 0.16]
            if not together and near_mel:
                continue
            # прореживание по нарастанию: чем раньше в песне, тем реже
            stride = 1 if ramp > 0.85 else 2 if ramp > 0.45 else 3
            if k % stride:
                continue
            ml = [mel_events[x][1] for x in (j - 1, j) if 0 <= x < len(mel_events)]
            right = bool(ml) and sum(ml) / len(ml) < 3      # мелодия слева → вторая рука справа
            base = local_lane(acc_seq, k, 3, 6) if right else local_lane(acc_seq, k, 0, 3)
            if prev_acc_lane is not None and t - prev_acc_t < 0.45:
                # раскачка левой руки: 0-2-0-2 / 1-3-1-3
                if base == prev_acc_lane:
                    base = prev_acc_lane + (2 if rock % 2 == 0 else -2)
                    if base < 0 or base > 6:
                        base = prev_acc_lane - (2 if rock % 2 == 0 else -2)
                rock += 1
            base = max(0, min(L - 1, base))
            if ml and min(abs(base - q) for q in ml) < 2:
                base = min(ml) - 2 if min(ml) >= 2 and not right else max(ml) + 2
                base = max(0, min(L - 1, base))
            if together and t - last_double < 0.5:
                continue
            typ, dur = 0, 0.0
            placed = ch.place(t, base, typ, dur, gap=0.14)
            if placed is None:
                continue
            if together:
                last_double = t
            prev_acc_lane, prev_acc_t = placed, t
            bisect.insort(times, t)

    # --- 4. «Простой»: редкие двойные — только на сильных местах после пауз (без сложных сочетаний)
    ch.notes.sort(key=lambda c: (c[0], c[1]))
    return ch.notes


def build_virtuoso(all_notes, beat):
    """«Виртуоз»: почти все ноты произведения (цель — не меньше 90%).
    Каждый момент звучания — клавиша (аккорд — двойная), дорожка по высоте ноты,
    быстрые пассажи — глиссандо, длинные ноты — долгие клавиши."""
    ch = Chart()
    groups = groups_of(sorted(all_notes), eps=0.045)
    tops = [max(g, key=lambda n: n[2]) for g in groups]
    seq = sorted((n[0], n[1], n[2]) for n in tops)
    covered = 0
    prev_t, prev_p, prev_dir = -1e9, None, 0
    for gi, g in enumerate(groups):
        top = max(g, key=lambda n: n[2])
        t, dur, p = top[0], top[1], top[2]
        lane = local_lane(seq, gi, 0, L - 1, win=1.6)
        d = 0 if prev_p is None else (p > prev_p) - (p < prev_p)
        fast = t - prev_t < 0.115
        nxt = groups[gi + 1][0][0] if gi + 1 < len(groups) else 1e9
        if fast and d != 0 and d == prev_dir and len(g) == 1:
            typ, hd = 2, 0.0                                   # пассаж — глиссандо
        elif dur >= max(0.6, 1.0 * beat) and nxt - t >= 0.45:
            typ, hd = 1, min(dur, nxt - t - 0.08)
        else:
            typ, hd = 0, 0.0
        got = ch.place(t, lane, typ, hd, gap=0.06 if typ == 2 else 0.085)
        if got is None and typ == 1:
            got = ch.place(t, lane, 0, 0, gap=0.085)
        if got is not None:
            covered += len(g)
            pitches = sorted({n[2] for n in g}, reverse=True)
            want = min(3, max(1, round(0.9 * len(g))), len(pitches))   # аккорд: до трёх клавиш сразу
            if typ != 2 and want > 1:
                used = {got}
                for q in pitches[1:want]:
                    off = max(1, min(5, round((p - q) / 3.5)))
                    for l2 in (got - off, got + off, got - off - 1, got + off + 1, got - 1, got + 1, got - 2, got + 2):
                        if 0 <= l2 < L and l2 not in used and ch.free(l2, t, 0.085):
                            ch.place(t, l2, 0, 0, gap=0.085)
                            used.add(l2)
                            break
        prev_t, prev_p, prev_dir = t, p, d
    ch.notes.sort(key=lambda c: (c[0], c[1]))
    total = sum(len(g) for g in groups)
    return ch.notes, covered / max(1, total)


def level(chart, dur):
    if not chart:
        return 1
    ts = sorted(c[0] for c in chart if c[2] != 2) + sorted(c[0] for c in chart if c[2] == 2)[::2]
    ts.sort()
    nps = len(ts) / max(30.0, dur)
    peak, j = 0, 0
    for i in range(len(ts)):
        while ts[i] - ts[j] > 4:
            j += 1
        peak = max(peak, i - j + 1)
    return round(nps * 1.0 + peak / 4 * 0.45, 3)


# Сложность как в Pianista: «Простой» 1–4, «Сложный» 5–8, «Виртуоз» 9–10, 11 — суперсложный.
# Пороги считаются по всему каталогу (доли), сохраняются в songs/bounds.json — их же использует импорт.
SPLITS = {'easy': (1, [0.25, 0.5, 0.75]), 'hard': (5, [0.25, 0.5, 0.75]), 'virt': (9, [0.5, 0.92])}


def make_bounds(raws):
    out = {}
    for m, (base, qs) in SPLITS.items():
        v = sorted(raws[m])
        out[m] = {'base': base, 'cut': [v[min(len(v) - 1, int(q * len(v)))] for q in qs]}
    return out


def to_level(bounds, mode, raw):
    b = bounds[mode]
    return b['base'] + sum(1 for c in b['cut'] if raw >= c)


def express(music, mel_keys, beat):
    """Громкость нот как у живого пианиста: от неё зависит, какая запись рояля звучит
    (тихий, средний или сильный удар). Если в MIDI своя динамика — только растягиваем её."""
    import math, random
    vels = [m[3] for m in music]
    if len(set(vels)) >= 8:
        lo, hi = min(vels), max(vels)
        for m in music:
            m[3] = int(round(40 + (m[3] - lo) / max(1, hi - lo) * 75))
        return
    rnd = random.Random(len(music))
    by_t = {}
    for m in music:
        by_t.setdefault(round(m[0], 2), []).append(m)
    for m in music:
        t = m[0]
        v = 70
        if (round(t, 3), m[2]) in mel_keys:
            v += 16                                            # мелодия поёт
        else:
            grp = by_t[round(t, 2)]
            v += -6 if m[2] == min(x[2] for x in grp) and m[2] < 55 else -14   # бас мягче, середина ещё тише
        if beat and abs(t / beat - round(t / beat)) < 0.06:
            v += 5                                             # опора на долю
        v += 11 * math.sin(t * 2 * math.pi / 14.0) + 5 * math.sin(t * 2 * math.pi / 5.3)   # фразы: нарастания и спады
        v += rnd.uniform(-4, 4)
        m[3] = int(max(35, min(118, round(v))))


def build_one(s):
    tracks, beat = read_notes(os.path.join(ROOT, 'midi', s['file']), s.get('factor', 1.0))
    nonempty = [i for i, tr in enumerate(tracks) if tr]
    mel_tr = s.get('melody', nonempty[0] if nonempty else 0)
    mel_tr = mel_tr if isinstance(mel_tr, list) else [mel_tr]
    bass_tr = s.get('bass', nonempty[1] if len(nonempty) > 1 else None)
    bass_tr = [] if bass_tr is None else (bass_tr if isinstance(bass_tr, list) else [bass_tr])
    split = s.get('split')
    src = sorted(n for i in mel_tr for n in tracks[i])
    mel_src = [n for n in src if split is None or n[2] >= split]
    mel = skyline(mel_src)
    mel_set = {(round(n[0], 3), n[2]) for n in mel}
    # вторые голоса правой руки — для двойных клавиш в мелодии
    mel_chords = {}
    for g in groups_of(mel_src):
        if len(g) > 1:
            top = max(g, key=lambda n: n[2])
            sec = sorted((n for n in g if n is not top), key=lambda n: -n[2])[0]
            mel_chords[round(top[0], 2)] = sec[2]
    acc = sorted([n for n in src if (round(n[0], 3), n[2]) not in mel_set and split is not None and n[2] < split] +
                 [n for i in bass_tr if i not in mel_tr for n in tracks[i]])
    music = sorted([[round(n[0] + LEAD, 3), round(n[1], 3), n[2], n[3]] for tr in tracks for n in tr])
    express(music, {(round(n[0] + LEAD, 3), n[2]) for n in mel}, beat)
    end = max(n[0] + n[1] for n in music) + 2.0
    item = dict(id=s['id'], title=s['title'], composer=s['composer'], duration=round(end, 1), music=music)
    for mode in ('easy', 'hard'):
        # подбираем прореживание: «Простой» — не больше ~1.7 клавиши в секунду, «Сложный» — ~4.6
        target = 1.7 if mode == 'easy' else 4.6
        g = 0.3 if mode == 'easy' else 0.1
        dur = max(30.0, end - LEAD)
        for _ in range(12):
            ch = build_chart(mel, mel_chords if mode == 'hard' else {}, acc, beat, mode, g)
            weight = sum(0.5 if c[2] == 2 else 1 for c in ch)
            if weight / dur <= target:
                break
            g *= 1.18
        item[mode] = ch
    all_notes = [(n[0], n[1], n[2], n[3]) for tr in tracks for n in tr]
    item['virt'], cov = build_virtuoso(all_notes, beat)
    item['raw'] = {m: level(item[m], end) for m in ('easy', 'hard', 'virt')}
    h = item['hard']
    print('%-15s %4.0f c  простой %4d (%.1f)  сложный %4d (%.1f)  виртуоз %4d (%.1f, нот %d%%)  долгих %3d  глиссандо %3d  двойных %3d' % (
        s['id'], end, len(item['easy']), item['raw']['easy'], len(h), item['raw']['hard'],
        len(item['virt']), item['raw']['virt'], round(cov * 100),
        sum(1 for c in h if c[2] == 1), sum(1 for c in h if c[2] == 2),
        sum(1 for a, b in zip(h, h[1:]) if a[0] == b[0])), file=sys.stderr)
    return item


def _job(s):
    item = build_one(s)
    from grid_convert import convert_song   # новая механика нот: сетка из 11 позиций
    convert_song(item)
    with open(os.path.join(ROOT, 'songs', s['id'] + '.json'), 'w', encoding='utf-8') as f:
        json.dump(item, f, ensure_ascii=False, separators=(',', ':'))
    return s['id']


def main():
    from multiprocessing import Pool
    with open(CATALOG, encoding='utf-8') as f:
        catalog = json.load(f)
    only = set(sys.argv[1:])
    todo = [s for s in catalog if not only or s['id'] in only]
    with Pool(os.cpu_count() or 2) as p:
        for _ in p.imap_unordered(_job, todo):
            pass
    items = {}
    for s in catalog:
        it = json.load(open(os.path.join(ROOT, 'songs', s['id'] + '.json'), encoding='utf-8'))
        it.pop('music', None)
        items[s['id']] = it
    bounds = make_bounds({m: [it['raw'][m] for it in items.values()] for m in SPLITS})
    with open(os.path.join(ROOT, 'songs', 'bounds.json'), 'w', encoding='utf-8') as f:
        json.dump(bounds, f, indent=1)
    index = []
    for s in catalog:
        item = items[s['id']]
        lv = {m: to_level(bounds, m, item['raw'][m]) for m in SPLITS}
        index.append(dict(id=item['id'], title=item['title'], composer=item['composer'],
                          country=s.get('country', ''), years=s.get('years', ''), duration=item['duration'],
                          easy=len(item['easy']), hard=len(item['hard']), virt=len(item.get('virt', [])),
                          level=lv, pianista=bool(s.get('pianista'))))
        for k in ('group', 'groupTitle', 'part'):
            if s.get(k) not in (None, ''): index[-1][k] = s[k]
    with open(os.path.join(ROOT, 'songs', 'index.json'), 'w', encoding='utf-8') as f:
        json.dump(index, f, ensure_ascii=False, indent=0, separators=(',', ':'))


if __name__ == '__main__':
    main()

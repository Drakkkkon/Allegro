class_name Core
## Чистая логика уровней: производные сложности, модель двух рук, сведение дорожек.
## Порт из js/game.js (deriveMode, limitFingers, remapLanes) — результаты должны совпадать.

const PORTRAIT := {
	"Джон Филип Соуза": "sousa",
	"Жорж Бизе": "bizet",
	"Иоганн Штраус (сын)": "strauss",
	"Шарль-Валантен Алькан": "alkan",
	"Николай Римский-Корсаков": "rimsky",
	"Модест Мусоргский": "mussorgsky",
	"Феликс Мендельсон": "mendelssohn",
	"Карл Черни": "czerny",
	"Фридрих Кулау": "kuhlau",
	"Ян Ладислав Дусик": "dussek",
	"Муцио Клементи": "clementi",
	"Йозеф Гайдн": "haydn",
	"Жан-Филипп Рамо": "rameau",
	"Доменико Скарлатти": "scarlatti",
	"Георг Фридрих Гендель": "handel",
	"Александр Бородин": "borodin",
	"Александр Скрябин": "scriabin",
	"Антонио Вивальди": "vivaldi",
	"Вольфганг Амадей Моцарт": "mozart",
	"Джузеппе Верди": "verdi",
	"Иоганн Себастьян Бах": "bach",
	"Иоганнес Брамс": "brahms",
	"Исаак Альбенис": "albeniz",
	"Клод Дебюсси": "debussy",
	"Леопольд Годовский": "godowsky",
	"Людвиг ван Бетховен": "beethoven",
	"Милий Балакирев": "balakirev",
	"Морис Равель": "ravel",
	"Мориц Мошковский": "moszkowski",
	"Никколо Паганини": "paganini",
	"Пётр Чайковский": "tchaikovsky",
	"Роберт Шуман": "schumann",
	"Сергей Рахманинов": "rachmaninoff",
	"Скотт Джоплин": "joplin",
	"Том Тёрпин": "turpin",
	"Ференц Лист": "liszt",
	"Франц Шуберт": "schubert",
	"Фредерик Шопен": "chopin",
	"Фридрих Бургмюллер": "burgmuller",
	"Эдвард Григ": "grieg",
	"Энрике Гранадос": "granados",
	"Эрик Сати": "satie"
}

const MODES := ["lite", "easy", "mid", "hard", "virt"]
const MODE_NAME := {"lite": "Лайт", "easy": "Начальный", "mid": "Средний", "hard": "Сложный", "virt": "Виртуоз"}
const LMAP := {4: [0, 0, 1, 1, 2, 3, 3], 6: [0, 1, 2, 2, 3, 4, 5]}

static func _sort_t(a: Array, b: Array) -> bool:
	return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])

static func derive_mode(song: Dictionary, mode: String) -> Array:
	if mode == "lite":
		return _thin(song.get("easy", []), 2.0, 0.6, 1, 0.38, true)
	if mode == "lite_old":
		var e: Array = (song.get("easy", []) as Array).duplicate()
		e.sort_custom(func(a, b): return a[0] < b[0])
		var out: Array = []
		var last := -9.0
		var busy := -9.0
		for n in e:
			if n[0] < busy or n[0] - last < 0.62:
				continue
			var m: Array = (n as Array).duplicate()
			if int(m[2]) == 2 or (int(m[2]) == 1 and float(m[3]) < 0.45):
				m[2] = 0
				m[3] = 0.0
			out.append(m)
			last = m[0]
			busy = (m[0] + m[3] + 0.15) if int(m[2]) == 1 else m[0]
		return out
	# Лайт — главная мелодия одной рукой; остальные уровни — игра двумя руками (мелодия сверху + бас/аккомпанемент),
	# рисунок нот сохраняется, ограничивается только скорость (нот в секунду), повторы на дорожке и размер аккорда.
	if mode == "easy":
		return _thin(song.get("hard", []), 3.0, 0.5, 2, 0.30, true)
	if mode == "mid":
		return _thin(song.get("hard", []), 4.0, 0.4, 2, 0.22, true)
	if mode == "hard":
		return _thin(song.get("virt", []), 5.5, 0.22, 2, 0.15, false)
	if mode == "virt":
		return _thin(song.get("virt", []), 7.5, 0.15, 3, 0.10, false)
	return song.get(mode, [])

## Прореживание с сохранением рисунка. cap — максимум «моментов» (групп нот) в скользящем окне 1 с,
## lane_gap — мин. пауза между нотами на одной дорожке, chord — макс. нот в аккорде (остаются крайние: мелодия и бас),
## min_gap — мин. пауза между моментами.
static func _thin(src: Array, cap: float, lane_gap: float, chord: int, min_gap: float, no_gliss: bool) -> Array:
	var h: Array = src.duplicate()
	h.sort_custom(_sort_t)
	var res: Array = []
	var lane_last := {}
	var kept_t: Array = []
	var last_t := -9.0
	var i := 0
	while i < h.size():
		var t: float = h[i][0]
		var g: Array = []
		while i < h.size() and h[i][0] - t < 0.02:
			g.append(h[i])
			i += 1
		if t - last_t < min_gap:
			continue
		if g.size() > 1 and t - last_t < 1.5 / cap:
			g.sort_custom(func(a, b): return int(a[1]) < int(b[1]))
			g = [g[-1]]
		if g.size() > chord:
			g.sort_custom(func(a, b): return int(a[1]) < int(b[1]))
			g = [g[0], g[-1]] if chord >= 2 else [g[-1]]
		var ok: Array = []
		for n in g:
			var ln := int(n[1])
			if lane_last.has(ln) and t - lane_last[ln] < lane_gap:
				continue
			ok.append(n)
		if ok.is_empty():
			continue
		while not kept_t.is_empty() and kept_t[0] < t - 1.0:
			kept_t.pop_front()
		if kept_t.size() >= int(cap):
			continue
		for n in ok:
			var m: Array = (n as Array).duplicate()
			if no_gliss and int(m[2]) == 2:
				m[2] = 0
				m[3] = 0.0
			res.append(m)
			lane_last[int(m[1])] = t + (float(m[3]) if int(m[2]) == 1 else 0.0)
		kept_t.append(t)
		last_t = t
	return res

## Модель рук: у каждого пальца своя дорожка и момент, когда он освободится (0.03 с на дорожку).
static func limit_fingers(raw: Array, limit: int) -> Array:
	if limit <= 0:
		return raw
	var arr: Array = raw.duplicate()
	arr.sort_custom(_sort_t)
	var fl: Array = []
	for k in limit:
		fl.append({"lane": -1, "free": -1.0})
	var out: Array = []
	var i := 0
	while i < arr.size():
		var t: float = arr[i][0]
		var g: Array = []
		while i < arr.size() and arr[i][0] - t < 0.02:
			g.append(arr[i])
			i += 1
		g.sort_custom(func(a, b):
			var ha := 1 if (int(a[2]) == 1 or int(a[2]) == 2) else 0
			var hb := 1 if (int(b[2]) == 1 or int(b[2]) == 2) else 0
			if ha != hb:
				return ha > hb
			return float(a[3]) > float(b[3]))
		for n in g:
			var best = null
			var bd := 1e9
			for f in fl:
				if f.free > t + 0.005:
					continue
				var d: float = 0.0 if f.lane < 0 else absf(f.lane - int(n[1]))
				if f.lane >= 0 and f.free + d * 0.03 > t + 0.005:
					continue
				if d < bd:
					bd = d
					best = f
			if best == null:
				continue
			best.lane = int(n[1])
			best.free = t + ((float(n[3]) + 0.03) if (int(n[2]) == 1 or int(n[2]) == 2) else 0.07)
			out.append(n)
	return out

static func remap_lanes(raw: Array, n: int) -> Array:
	if not LMAP.has(n):
		return raw
	var map: Array = LMAP[n]
	var arr: Array = raw.duplicate()
	arr.sort_custom(_sort_t)
	var out: Array = []
	var busy := {}
	for s in arr:
		var l: int = map[int(s[1])]
		if int(s[2]) == 5:
			l = mini(l, n - 2)
		var m: Array = (s as Array).duplicate()
		m[1] = l
		if busy.has(l) and m[0] < busy[l] - 0.001:
			continue
		var dup := false
		for k in range(maxi(0, out.size() - 6), out.size()):
			if int(out[k][1]) == l and absf(out[k][0] - m[0]) < 0.02:
				dup = true
				break
		if dup:
			continue
		out.append(m)
		busy[l] = (m[0] + float(m[3]) + 0.05) if int(m[2]) == 1 else m[0] + 0.02
	return out

## Итоговая раскладка клавиш для игры: [t, lane, type, dur]
static func chart(song: Dictionary, mode: String, fingers: int, lanes: int) -> Array:
	var raw := derive_mode(song, mode)
	raw = stylize(raw, mode)
	var lim := 2 if fingers == 2 else (0 if (mode == "easy" or mode == "lite") else 3)
	raw = limit_fingers(raw, lim)
	return remap_lanes(raw, lanes)

## Разнообразие рисунка: широкие ноты на соседних дорожках, свайпы (флики) на пробегах, длинные ноты в медленных местах.
## Типы: 0 тап, 1 удержание, 2 скольжение, 3 свайп вправо, 4 свайп влево, 5 широкая (две соседние дорожки).
static func stylize(raw: Array, mode: String) -> Array:
	if mode == "lite" or mode == "easy" or raw.size() < 4:
		return raw
	var arr: Array = raw.duplicate(true)
	arr.sort_custom(_sort_t)
	var groups: Array = []
	var i := 0
	while i < arr.size():
		var t: float = arr[i][0]
		var g: Array = []
		while i < arr.size() and arr[i][0] - t < 0.02:
			g.append(arr[i])
			i += 1
		groups.append(g)
	var gaps: Array = []
	for k in range(1, groups.size()):
		gaps.append(groups[k][0][0] - groups[k - 1][0][0])
	gaps.sort()
	var med: float = gaps[gaps.size() / 2] if gaps.size() > 0 else 0.4
	var gapmax := clampf(med * 2.0, 0.22, 0.4)
	var minrun := 4 if mode == "mid" else 3
	var spacing := 0.8 if mode == "mid" else (0.5 if mode == "hard" else 0.35)
	# широкие ноты
	for g in groups:
		if g.size() == 2 and int(g[0][2]) == 0 and int(g[1][2]) == 0 and absi(int(g[0][1]) - int(g[1][1])) == 1:
			var lo: Array = g[0] if int(g[0][1]) < int(g[1][1]) else g[1]
			lo[2] = 5
			lo[3] = 0.0
			g.resize(1)
			g[0] = lo
	# свайпы на пробегах
	var out: Array = []
	var last_flick := -9.0
	var k := 0
	while k < groups.size():
		var g: Array = groups[k]
		var ok := g.size() == 1 and int(g[0][2]) == 0
		if ok and g[0][0] - last_flick >= spacing and k + minrun - 1 < groups.size():
			var s := 0
			var j := k
			while j + 1 < groups.size() and groups[j + 1].size() == 1 and int(groups[j + 1][0][2]) == 0 and groups[j + 1][0][0] - groups[j][0][0] <= gapmax:
				var d := int(groups[j + 1][0][1]) - int(groups[j][0][1])
				if absi(d) != 1 or (s != 0 and signi(d) != s):
					break
				s = signi(d)
				j += 1
			if j - k + 1 >= minrun and s != 0:
				var f: Array = (groups[k][0] as Array).duplicate()
				f[2] = 3 if s > 0 else 4
				f[3] = 0.0
				out.append(f)
				out.append((groups[j][0] as Array).duplicate())
				last_flick = groups[j][0][0]
				k = j + 1
				continue
		for n in g:
			out.append(n)
		k += 1
	# длинные ноты в медленных местах
	out.sort_custom(_sort_t)
	for q in range(out.size()):
		var n: Array = out[q]
		if int(n[2]) != 0:
			continue
		var nxt := 99.0
		for r in range(q + 1, out.size()):
			if out[r][0] - n[0] > 0.02:
				nxt = out[r][0]
				break
		var prv := 99.0
		if q > 0:
			prv = n[0] - out[q - 1][0]
		if nxt - n[0] >= 0.9 and nxt < 90.0 and (q % 2 == 0):
			n[2] = 1
			n[3] = clampf(nxt - n[0] - 0.3, 0.4, 1.5)
	return out

static func levels_of(lv: Dictionary) -> Dictionary:
	var e: int = int(lv.get("easy", 1))
	var h: int = int(lv.get("hard", e))
	return {"lite": maxi(1, roundi(e * 0.6)), "easy": e, "mid": maxi(e, roundi((e + h) / 2.0)), "hard": h, "virt": int(lv.get("virt", h))}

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

## Сложность как в Pianista: Лайт, Нормал, Техника и Мастер; у каждой пьесы на каждой сложности свой уровень 1–9,
## у Мастера уровень не показывается («?»). Дорожек всегда 6, как в Pianista.
const MODES := ["light", "normal", "tech", "master"]
const MODE_NAME := {"light": "Лайт", "normal": "Нормал", "tech": "Техника", "master": "Мастер"}
const LANES := 6
## Старые сохранения (пять уровней) переводятся на новые названия.
const MODE_OLD := {"lite": "light", "easy": "light", "mid": "normal", "hard": "tech", "virt": "master"}
const LMAP := {4: [0, 0, 1, 1, 2, 3, 3], 6: [0, 1, 2, 2, 3, 4, 5]}

static func _sort_t(a: Array, b: Array) -> bool:
	return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])

static func derive_mode(song: Dictionary, mode: String) -> Array:
	mode = MODE_OLD.get(mode, mode)
	# Лайт — главная мелодия, одиночные ноты, редкие удержания: играется одним пальцем.
	if mode == "light":
		return _thin(song.get("easy", []), 2.2, 0.55, 1, 0.33, true)
	# Нормал — «почти все ноты» мелодии и баса, появляются двойные, удержания и глиссандо.
	if mode == "normal":
		return _thin(song.get("hard", []), 3.8, 0.36, 2, 0.19, false)
	# Техника — больше нот и сложнее связки: быстрые пассажи, частые двойные.
	if mode == "tech":
		return _thin(song.get("virt", []), 5.8, 0.2, 2, 0.12, false)
	# Мастер — почти полный текст произведения, всё ещё проходимый двумя пальцами.
	if mode == "master":
		return _thin(song.get("virt", []), 8.0, 0.13, 2, 0.085, false)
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
static func chart(song: Dictionary, mode: String, fingers: int, lanes: int = LANES) -> Array:
	mode = MODE_OLD.get(mode, mode)
	var raw := derive_mode(song, mode)
	raw = stylize(raw, mode)
	var lim := 1 if mode == "light" else (2 if fingers == 2 else 3)
	raw = limit_fingers(raw, lim)
	if mode == "light":
		raw = _light_holds(raw)
	return remap_lanes(raw, LANES)

## Лайт как в Pianista: в основном одиночные тапы, удержание — только на действительно долгих нотах
## и не чаще, чем на каждой пятой ноте.
static func _light_holds(raw: Array) -> Array:
	var out: Array = []
	var since := 99
	for n in raw:
		var m: Array = (n as Array).duplicate()
		if int(m[2]) == 1:
			if float(m[3]) >= 0.9 and since >= 4:
				since = 0
			else:
				m[2] = 0
				m[3] = 0.0
				since += 1
		else:
			since += 1
		out.append(m)
	return out

## Как в Pianista: одиночные ноты, двойные (аккорд из двух), длинные и глиссандо — ряд светящихся нот на соседних дорожках,
## который проводится одним движением пальца. Типы: 0 тап, 1 удержание, 2 глиссандо.
static func stylize(raw: Array, mode: String) -> Array:
	mode = MODE_OLD.get(mode, mode)
	if mode == "light" or raw.size() < 4:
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
	var gapmax := clampf(med * 2.0, 0.2, 0.36)
	# глиссандо: в Нормале — только длинные ровные пробежки, в Технике и Мастере — короче и чаще
	var minrun := 5 if mode == "normal" else (4 if mode == "tech" else 3)
	var k := 0
	while k < groups.size():
		var g: Array = groups[k]
		if g.size() == 1 and int(g[0][2]) == 0:
			var s := 0
			var j := k
			while j + 1 < groups.size() and groups[j + 1].size() == 1 and int(groups[j + 1][0][2]) == 0 and groups[j + 1][0][0] - groups[j][0][0] <= gapmax:
				var d := int(groups[j + 1][0][1]) - int(groups[j][0][1])
				if absi(d) != 1 or (s != 0 and signi(d) != s):
					break
				s = signi(d)
				j += 1
			if j - k + 1 >= minrun and s != 0:
				for q in range(k, j + 1):
					groups[q][0][2] = 2
					groups[q][0][3] = 0.0
				k = j + 1
				continue
		k += 1
	var out: Array = []
	for g in groups:
		for n in g:
			out.append(n)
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
		# пауза после ноты, начиная с которой нота становится длинной: в Технике и Мастере — короче
		var hold_gap := 0.9 if mode == "normal" else 0.55
		if nxt - n[0] >= hold_gap and nxt < 90.0 and (q % 2 == 0):
			n[2] = 1
			n[3] = clampf(nxt - n[0] - 0.25, 0.3, 1.5)
	return out

## Уровни 1–9 для каждой сложности (по плотности нот из каталога). Мастер — 0, на экране «?».
static func levels_of(lv: Dictionary) -> Dictionary:
	var e: int = int(lv.get("easy", 1))
	var h: int = int(lv.get("hard", e + 4))
	var v: int = int(lv.get("virt", h + 1))
	return {"light": clampi(e, 1, 4), "normal": clampi(roundi((e + h) / 2.0), 2, 7), "tech": clampi(h + (1 if v >= 10 else 0), 4, 9), "master": 0}

static func level_text(n: int) -> String:
	return "?" if n <= 0 else str(n)

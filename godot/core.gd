class_name Core
## Логика уровней новой механики нот (2.3.0): сетка из 11 позиций, ноты между клавишами,
## удержания и глиссандо. Чарт игры — массив [t, позиция 0..10, тип, длительность];
## тип: 0 тап, 1 удержание, 2 глиссандо (точка, которую проводят пальцем / держат клавишу).
## На клавиши позиции переводит LaneLayout уже в игре (4, 6 или 11 клавиш).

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

const GRID := 11                 ## позиций на сетке
const OLD_LANES := 7             ## прежний формат чартов (до 2.3.0, импорт и редактор)
const LANES := 6                 ## клавиш по умолчанию
const KEY_MODES := [4, 6, 11]

## Сложность как в Pianista: Лайт, Нормал, Техника, Мастер; уровень 1–9, у Мастера «?».
const MODES := ["light", "normal", "tech", "master"]
const MODE_NAME := {"light": "Лайт", "normal": "Нормал", "tech": "Техника", "master": "Мастер"}
const MODE_OLD := {"lite": "light", "easy": "light", "mid": "normal", "hard": "tech", "virt": "master"}

const TAP := 0
const HOLD := 1
const SLIDE := 2

static func _sort_t(a: Array, b: Array) -> bool:
	return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])

## Песня в прежнем формате (7 дорожек, свайпы 3/4, широкие 5) → сетка из 11 позиций.
static func to_grid(raw: Array) -> Array:
	var out: Array = []
	for n in raw:
		var l := float(n[1])
		var typ := int(n[2])
		var pos := roundi(l * (GRID - 1) / float(OLD_LANES - 1))
		if typ == 5:                       # широкая нота на две дорожки — между ними
			pos = roundi((l + 0.5) * (GRID - 1) / float(OLD_LANES - 1))
			typ = TAP
		elif typ > SLIDE:
			typ = TAP
		out.append([float(n[0]), clampi(pos, 0, GRID - 1), typ, float(n[3]) if typ == HOLD else 0.0])
	return out

static func grid_chart(song: Dictionary, key: String) -> Array:
	var c: Array = song.get(key, [])
	if int(song.get("grid", OLD_LANES)) == GRID:
		return c
	return to_grid(c)

static func derive_mode(song: Dictionary, mode: String) -> Array:
	mode = MODE_OLD.get(mode, mode)
	# Лайт — главная мелодия, одиночные ноты, редкие удержания.
	if mode == "light":
		return _fill_gaps(_thin(grid_chart(song, "easy"), 2.2, 0.55, 1, 0.33, true), _thin(grid_chart(song, "virt"), 2.2, 0.55, 1, 0.33, true))
	# Нормал — мелодия и бас, двойные, удержания и глиссандо.
	if mode == "normal":
		return _fill_gaps(_thin(grid_chart(song, "hard"), 3.8, 0.36, 2, 0.19, false), _thin(grid_chart(song, "virt"), 3.8, 0.36, 2, 0.19, false))
	# Техника — больше нот и сложнее связки.
	if mode == "tech":
		return _thin(grid_chart(song, "virt"), 5.8, 0.2, 2, 0.12, false)
	# Мастер — те же ноты, что в «Технике»; отличие только в правилах: две ошибки, на третьей игра начинается заново.
	if mode == "master":
		return derive_mode(song, "tech")
	return grid_chart(song, mode)

## В части произведений в лёгких картах пропущены целые отрезки (по 10–60 с без нот, пока музыка играет).
## Дыры длиннее GAP_MAX заполняются нотами из полной карты, прореженной по тем же правилам.
const GAP_MAX := 7.0
static func _fill_gaps(base: Array, src: Array) -> Array:
	if src.is_empty():
		return base
	var b: Array = base.duplicate()
	b.sort_custom(_sort_t)
	var s: Array = src.duplicate()
	s.sort_custom(_sort_t)
	var extra: Array = []
	var prev := float(s[0][0]) - 1.0 if b.is_empty() else minf(float(b[0][0]), float(s[0][0]) - 1.0)
	var pts: Array = [-1.0]
	for n in b:
		pts.append(float(n[0]))
	pts.append(float(s[-1][0]) + 99.0)
	for i in range(pts.size() - 1):
		var a: float = pts[i]
		var e: float = pts[i + 1]
		if e - a <= GAP_MAX:
			continue
		for n in s:
			var t: float = n[0]
			if t > a + 0.6 and t < e - 0.6:
				extra.append(n)
	if extra.is_empty():
		return base
	var out: Array = b + extra
	out.sort_custom(_sort_t)
	_fix_slides(out)
	return out

## Прореживание с сохранением рисунка. cap — максимум моментов в окне 1 с, lane_gap — пауза между нотами
## на одной позиции, chord — нот в аккорде (остаются крайние), min_gap — пауза между моментами.
## Точки глиссандо (тип 2) идут цепочкой и не прореживаются по отдельности.
static func _thin(src: Array, cap: float, lane_gap: float, chord: int, min_gap: float, no_slide: bool) -> Array:
	var h: Array = src.duplicate()
	h.sort_custom(_sort_t)
	var res: Array = []
	var lane_last := {}
	var kept_t: Array = []
	var last_t := -9.0
	var in_slide := false
	var i := 0
	while i < h.size():
		var t: float = h[i][0]
		var g: Array = []
		while i < h.size() and h[i][0] - t < 0.02:
			g.append(h[i])
			i += 1
		var slide := g.size() == 1 and int(g[0][2]) == SLIDE
		if slide and in_slide and not no_slide:
			res.append((g[0] as Array).duplicate())
			last_t = t
			continue
		in_slide = false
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
			if int(m[2]) == SLIDE:
				if no_slide:
					m[2] = TAP
				else:
					in_slide = true
			res.append(m)
			lane_last[int(m[1])] = t + (float(m[3]) if int(m[2]) == HOLD else 0.0)
		kept_t.append(t)
		last_t = t
	_fix_slides(res)
	return res

## Глиссандо короче трёх точек превращается в обычные ноты; первая точка цепочки — тап.
static func _fix_slides(arr: Array) -> void:
	var i := 0
	while i < arr.size():
		if int(arr[i][2]) != SLIDE:
			i += 1
			continue
		var j := i
		while j + 1 < arr.size() and int(arr[j + 1][2]) == SLIDE and arr[j + 1][0] - arr[j][0] < 0.3:
			j += 1
		if j - i + 1 < 3:
			for k in range(i, j + 1):
				arr[k][2] = TAP
		elif i == 0 or int(arr[i - 1][2]) == SLIDE or arr[i][0] - arr[i - 1][0] > 0.3:
			arr[i][2] = TAP
		i = j + 1

## Модель рук: у каждого пальца своя позиция и момент, когда он освободится (0.016 с на позицию сетки).
## Точки глиссандо пальцы не занимают — их проводят тем же пальцем.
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
		if g.size() == 1 and int(g[0][2]) == SLIDE:
			out.append(g[0])
			continue
		g.sort_custom(func(a, b):
			var ha := 1 if int(a[2]) == HOLD else 0
			var hb := 1 if int(b[2]) == HOLD else 0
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
				if f.lane >= 0 and f.free + d * 0.016 > t + 0.005:
					continue
				if d < bd:
					bd = d
					best = f
			if best == null:
				continue
			best.lane = int(n[1])
			best.free = t + ((float(n[3]) + 0.03) if int(n[2]) == HOLD else 0.07)
			out.append(n)
	return out

## Итоговый чарт игры на сетке: [t, позиция 0..10, тип, длительность].
static func chart(song: Dictionary, mode: String, fingers: int, _keys: int = LANES) -> Array:
	mode = MODE_OLD.get(mode, mode)
	if mode == "master":
		mode = "tech"   # те же ноты; отличие «Мастера» — лимит ошибок
	var raw := derive_mode(song, mode)
	raw = stylize(raw, mode)
	var lim := 1 if mode == "light" else (2 if fingers == 2 else 3)
	raw = limit_fingers(raw, lim)
	if mode == "light":
		raw = _light_holds(raw)
	raw.sort_custom(_sort_t)
	return raw

## Лайт как в Pianista: в основном одиночные тапы, удержание — только на долгих нотах и не чаще каждой пятой.
static func _light_holds(raw: Array) -> Array:
	var out: Array = []
	var since := 99
	for n in raw:
		var m: Array = (n as Array).duplicate()
		if int(m[2]) == HOLD:
			if float(m[3]) >= 0.9 and since >= 4:
				since = 0
			else:
				m[2] = TAP
				m[3] = 0.0
				since += 1
		else:
			since += 1
		out.append(m)
	return out

## Типы нот по стилю пьесы: быстрые ровные пробежки по соседним позициям — глиссандо,
## долгие ноты в медленных местах — удержания. В Лайте ничего не добавляется.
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
	var minrun := 5 if mode == "normal" else (4 if mode == "tech" else 3)
	var k := 0
	while k < groups.size():
		var g: Array = groups[k]
		if g.size() == 1 and int(g[0][2]) == TAP:
			var s := 0
			var j := k
			while j + 1 < groups.size() and groups[j + 1].size() == 1 and int(groups[j + 1][0][2]) == TAP and groups[j + 1][0][0] - groups[j][0][0] <= gapmax:
				var d := int(groups[j + 1][0][1]) - int(groups[j][0][1])
				if absi(d) < 1 or absi(d) > 2 or (s != 0 and signi(d) != s):
					break
				s = signi(d)
				j += 1
			if j - k + 1 >= minrun and s != 0:
				for q in range(k + 1, j + 1):
					groups[q][0][2] = SLIDE
					groups[q][0][3] = 0.0
				k = j + 1
				continue
		k += 1
	var out: Array = []
	for g in groups:
		for n in g:
			out.append(n)
	out.sort_custom(_sort_t)
	var hold_gap := 0.9 if mode == "normal" else 0.55
	for q in range(out.size()):
		var n: Array = out[q]
		if int(n[2]) != TAP:
			continue
		var nxt := 99.0
		for r in range(q + 1, out.size()):
			if out[r][0] - n[0] > 0.02:
				nxt = out[r][0]
				break
		if nxt - n[0] >= hold_gap and nxt < 90.0 and (q % 2 == 0):
			n[2] = HOLD
			n[3] = clampf(nxt - n[0] - 0.25, 0.3, 1.5)
	return out

## Уровни 1–9 для каждой сложности (по плотности нот из каталога). Мастер — как «Техника».
static func levels_of(lv: Dictionary) -> Dictionary:
	var e: int = int(lv.get("easy", 1))
	var h: int = int(lv.get("hard", e + 4))
	var v: int = int(lv.get("virt", h + 1))
	return {"light": clampi(e, 1, 4), "normal": clampi(roundi((e + h) / 2.0), 2, 7), "tech": clampi(h + (1 if v >= 10 else 0), 4, 9), "master": clampi(h + (1 if v >= 10 else 0), 4, 9)}

static func level_text(n: int) -> String:
	return "?" if n <= 0 else str(n)

class_name RecLib
## Режим «Pianista · записи»: готовые записи (.ogg) + автокарты; в игре 6 дорожек, как в основном режиме.
## Данные лежат в res://data/pianista/ (подкладывает tools/build_godot.sh):
##   tracks.json            — каталог: id, название, композитор, длина (мс)
##   charts/{id}_4key.json  — карты нот: [{time_ms, lane 1..4, type}]
##   audio/{id}.ogg         — записи (в репозитории их нет, берутся из локального пака)
## Любой отсутствующий файл обрабатывается без падения: трек просто недоступен или получает запасную карту.

const DIR := "res://data/pianista/"
const FALLBACK_LEAD_MS := 2000
const FALLBACK_BEAT_MS := 500

static func tracks() -> Array:
	var path := DIR + "tracks.json"
	if not FileAccess.file_exists(path):
		return []
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out: Array = []
	if raw is Array:
		for t in raw:
			if t is Dictionary and t.has("id") and not t.get("hidden", false):
				out.append(t)
	return out

static func audio_path(id: int) -> String:
	return "%saudio/%d.ogg" % [DIR, id]

## Есть ли запись. В экспортированной сборке «сырых» .ogg нет, есть импортированный ресурс — его видит ResourceLoader.
static func has_audio(id: int) -> bool:
	var p := audio_path(id)
	return ResourceLoader.exists(p) or FileAccess.file_exists(p)

static func load_audio(id: int) -> AudioStream:
	var p := audio_path(id)
	if ResourceLoader.exists(p):
		var s := load(p) as AudioStream
		if s:
			return s
	if FileAccess.file_exists(p):
		return AudioStreamOggVorbis.load_from_file(p)
	return null

const DIFFS := ["light", "normal", "tech"]
const DIFF_NAME := {"light": "Лайт", "normal": "Нормал", "tech": "Техника"}

## Настоящая карта Pianista нужной сложности (только личная сборка: data/pianista/real/{id}_{light|normal|tech}.json).
## Позиции 0..11 хранятся как есть, их переводит в клавиши таблица Pianista (LaneLayout).
static func real_chart(id: int, diff: String) -> Array:
	var path := "%sreal/%d_%s.json" % [DIR, id, diff]
	if not FileAccess.file_exists(path):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary and d.get("notes") is Array:
		return d.notes
	return []

static func has_real(id: int) -> bool:
	return FileAccess.file_exists("%sreal/%d_normal.json" % [DIR, id])

## Карта в формате Аллегро 2.3: [t_сек, позиция 0..10, тип, длительность].
## Есть настоящая карта Pianista — играется как есть. Иначе три сложности делаются из карты записи:
## Лайт — только главные ноты без глиссандо, Нормал — прореженный рисунок, Техника — полный.
static func load_chart(id: int, length_ms: int, diff := "normal") -> Array:
	var real := real_chart(id, diff)
	if not real.is_empty():
		return real
	var base := _base_chart(id, length_ms)
	match diff:
		"light":
			return Core._thin(Core.stylize(base, "normal"), 2.2, 0.55, 1, 0.33, true)
		"tech":
			return Core.stylize(base, "tech")
	return Core._thin(Core.stylize(base, "normal"), 3.8, 0.36, 2, 0.19, false)

static func _base_chart(id: int, length_ms: int) -> Array:
	var raw: Array = []
	var path := "%scharts/%d_4key.json" % [DIR, id]
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary and d.get("notes") is Array:
			var shift := 0 if _min_lane(d.notes) < 1 else 1   # в файлах дорожки 1..4
			for n in d.notes:
				if not (n is Dictionary) or not n.has("time_ms") or not n.has("lane"):
					continue
				if not ["tap", "hold", "slide", "note", ""].has(str(n.get("type", "tap")).to_lower()):
					continue   # маркеры (такт, темп, событие) — не игровые ноты
				var lane := int(n.lane) - shift
				var t := int(n.time_ms)
				if lane < 0 or lane > 3 or t < 0 or (length_ms > 0 and t > length_ms):
					continue
				raw.append([t / 1000.0, lane, 0, 0.0])
	if raw.is_empty():
		raw = _fallback(length_ms)
	raw.sort_custom(Core._sort_t)
	return _to_grid(raw)

## Файлы карт рассчитаны на 4 дорожки (по высоте звука). Разносим их по сетке из 11 позиций: у каждой
## из четырёх две соседние позиции, повтор той же дорожки подряд уходит на соседнюю (в т.ч. между клавишами).
const SPREAD := [[0, 2], [4, 3], [6, 7], [10, 8]]
static func _to_grid(raw: Array) -> Array:
	var out: Array = []
	var last_l4 := -1
	var last_t := -9.0
	var alt := {}
	for n in raw:
		var l4 := clampi(int(n[1]), 0, 3)
		var pick := 0
		if l4 == last_l4 and float(n[0]) - last_t < 0.6:
			pick = 1 - int(alt.get(l4, 0))
		alt[l4] = pick
		var m: Array = (n as Array).duplicate()
		m[1] = SPREAD[l4][pick]
		out.append(m)
		last_l4 = l4
		last_t = float(n[0])
	return out

static func _min_lane(notes: Array) -> int:
	var m := 99
	for n in notes:
		if n is Dictionary and n.has("lane"):
			m = mini(m, int(n.lane))
	return m

static func _fallback(length_ms: int) -> Array:
	var out: Array = []
	var order := [0, 2, 1, 3, 0, 3, 1, 2]
	var t := FALLBACK_LEAD_MS
	var i := 0
	while t < length_ms - 2000:
		out.append([t / 1000.0, order[i % order.size()], 0, 0.0])
		t += FALLBACK_BEAT_MS
		i += 1
	return out

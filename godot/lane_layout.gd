class_name LaneLayout
extends RefCounted
## Перевод исходной позиции ноты (сетка lane 0..10, граничная 11) в игровые клавиши.
## Позиция ноты — дробная координата клавиши k ∈ [0, keys-1]. Если k не попадает в центр клавиши,
## нота «промежуточная»: рисуется между двумя клавишами и засчитывается при нажатии любой из них.
##
## Правила (rule):
##   BETWEEN — точная координата: u = lane / (grid-1), k = u·(keys-1); около центра (± tolerance) — одна клавиша,
##             иначе пара соседних. Для 6 клавиш чётные lane — центры клавиш, нечётные — ровно между ними,
##             как на сетке Pianista (11 позиций при 6 дорожках).
##   NEAREST — то же, но всегда ближайшая одна клавиша (без промежуточных нот).
##   DIRECT  — lane как номер клавиши (lane mod keys или с ограничением), для уже «клавишных» данных.
## Позиции вне сетки (lane > grid-1): EDGE_CLAMP — прижать к краю, EDGE_MARKER — убрать в маркеры.

enum Rule { TABLE, BETWEEN, NEAREST, DIRECT }

## Таблица Pianista: raw_lane 0..11 -> [visual_slot, accept_lanes]. Дробный слот — ровно между клавишами.
const TABLE_4 := [
	[0.0, [0]], [0.0, [0]], [0.5, [0, 1]], [1.0, [1]], [1.5, [1, 2]], [2.0, [2]], [2.5, [2, 3]],
	[3.0, [3]], [3.0, [3]], [3.0, [3]], [3.0, [3]], [3.0, [3]],
]
const TABLE_6 := [
	[0.0, [0]], [0.0, [0]], [1.0, [1]], [1.5, [1, 2]], [2.0, [2]], [2.5, [2, 3]], [3.0, [3]],
	[3.5, [3, 4]], [4.0, [4]], [4.5, [4, 5]], [5.0, [5]], [5.0, [5]],
]
enum Edge { CLAMP, MARKER }

var keys := 6
var grid := 11                 ## число позиций исходной сетки (0..grid-1)
var rule := Rule.TABLE
var edge := Edge.CLAMP
var tolerance := 0.2           ## доля ширины клавиши, в пределах которой нота считается центральной
var shift := 0                 ## сдвиг исходной позиции (lane + shift)
var mirror := false

class Slot:
	var pos := 0.0                       ## visual_slot: координата центра ноты в клавишах (0.5 — между 0 и 1)
	var keys := PackedInt32Array()       ## accept_lanes: клавиши, засчитывающие ноту (1 или 2)
	var between := false
	var dropped := false                 ## нота ушла в маркеры (EDGE_MARKER)
	var visual_slot: float:
		get: return pos
	var accept_lanes: PackedInt32Array:
		get: return keys

func _init(n_keys := 6, r := Rule.TABLE) -> void:
	keys = n_keys
	rule = r

static func rule_name(r: int) -> String:
	return ["Таблица Pianista", "Точно, с промежуточными", "Ближайшая клавиша", "Прямой номер"][r]

## Таблица есть для 4 и 6 клавиш; для 11 клавиш TABLE работает как BETWEEN.
func _table() -> Array:
	return TABLE_4 if keys == 4 else (TABLE_6 if keys == 6 else [])

func map_lane(raw_lane: int) -> Slot:
	var s := Slot.new()
	var l := raw_lane + shift
	var tab := _table() if rule == Rule.TABLE else []
	if not tab.is_empty():
		if l < 0 or l > tab.size() - 1:
			if edge == Edge.MARKER:
				s.dropped = true
				return s
			l = clampi(l, 0, tab.size() - 1)
		if mirror:
			l = tab.size() - 1 - l
		s.pos = float(tab[l][0])
		s.keys = PackedInt32Array(tab[l][1])
		s.between = s.keys.size() > 1
		if mirror:   # зеркально: слот отражается относительно середины
			s.pos = float(keys - 1) - s.pos
			var r := PackedInt32Array()
			for k in s.keys:
				r.insert(0, keys - 1 - k)
			s.keys = r
		return s
	if l < 0 or l > grid - 1:
		if edge == Edge.MARKER:
			s.dropped = true
			return s
		l = clampi(l, 0, grid - 1)
	if mirror:
		l = grid - 1 - l
	var k := 0.0
	match rule:
		Rule.DIRECT:
			k = float(clampi(l, 0, keys - 1))
		_:
			k = float(l) / float(grid - 1) * float(keys - 1)
	var near := roundi(k)
	if rule == Rule.BETWEEN and absf(k - near) > tolerance:
		var a := floori(k)
		s.keys = PackedInt32Array([a, mini(a + 1, keys - 1)])
		s.pos = k
		s.between = s.keys[0] != s.keys[1]
		if not s.between:
			s.keys = PackedInt32Array([a])
	else:
		s.keys = PackedInt32Array([clampi(near, 0, keys - 1)])
		s.pos = float(s.keys[0])
	return s

## Таблица для отладки: lane → «клавиша» или «клавиша1|клавиша2».
func describe() -> String:
	var parts := []
	for l in range(0, grid + 1):
		var s := map_lane(l)
		parts.append("%d→%s" % [l, "—" if s.dropped else "|".join(PackedStringArray(Array(s.keys).map(func(x): return str(x + 1))))])
	return "  ".join(PackedStringArray(parts))

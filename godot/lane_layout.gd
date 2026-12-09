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

enum Rule { BETWEEN, NEAREST, DIRECT }
enum Edge { CLAMP, MARKER }

var keys := 6
var grid := 11                 ## число позиций исходной сетки (0..grid-1)
var rule := Rule.BETWEEN
var edge := Edge.CLAMP
var tolerance := 0.2           ## доля ширины клавиши, в пределах которой нота считается центральной
var shift := 0                 ## сдвиг исходной позиции (lane + shift)
var mirror := false

class Slot:
	var pos := 0.0                       ## координата центра ноты в клавишах (0 — центр первой клавиши)
	var keys := PackedInt32Array()       ## клавиши, засчитывающие ноту (1 или 2)
	var between := false
	var dropped := false                 ## нота ушла в маркеры (EDGE_MARKER)

func _init(n_keys := 6, r := Rule.BETWEEN) -> void:
	keys = n_keys
	rule = r

static func rule_name(r: int) -> String:
	return ["Точно, с промежуточными", "Ближайшая клавиша", "Прямой номер"][r]

func map_lane(raw_lane: int) -> Slot:
	var s := Slot.new()
	var l := raw_lane + shift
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

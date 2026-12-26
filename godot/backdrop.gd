class_name Backdrop
extends Control
## Фон «Концертный зал»: прожектор, два качающихся луча и поднимающаяся золотая пыль.
const DUST := 18
var grad: GradientTexture2D
var dust := []
var t0 := 0.0
var dark := false
var paper: GradientTexture2D

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	g.colors = PackedColorArray([Color("2b3a2e"), Color("1f2a22"), Color("0c120e")])
	grad = GradientTexture2D.new()
	grad.gradient = g
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.0)
	grad.fill_to = Vector2(1.0, 0.62)
	grad.width = 128
	grad.height = 256
	for i in DUST:
		dust.append({"x": randf(), "p": randf(), "sp": 0.05 + randf() * 0.07, "r": 1.0 + randf() * 2.2})
	t0 = Time.get_ticks_msec() / 1000.0

func _process(_d: float) -> void:
	if dark:
		queue_redraw()

func _beam(cx: float, ang: float, len: float, half: float) -> void:
	var apex := Vector2(cx, -40.0)
	var dir := Vector2(sin(ang), cos(ang))
	var side := Vector2(dir.y, -dir.x)
	var b := apex + dir * len
	draw_polygon(PackedVector2Array([apex, b + side * half, b - side * half]), PackedColorArray([Color(1, 0.88, 0.63, 0.20), Color(1, 0.88, 0.63, 0.0), Color(1, 0.88, 0.63, 0.0)]))

func _draw() -> void:
	if not dark:
		if paper == null:
			var pg := Gradient.new()
			pg.offsets = PackedFloat32Array([0.0, 1.0])
			pg.colors = PackedColorArray([Color("efe8d2"), Color("e4dcc3")])
			paper = GradientTexture2D.new()
			paper.gradient = pg
			paper.fill = GradientTexture2D.FILL_RADIAL
			paper.fill_from = Vector2(0.5, 0.35)
			paper.fill_to = Vector2(1.0, 1.0)
			paper.width = 64
			paper.height = 128
		draw_texture_rect(paper, Rect2(Vector2.ZERO, size), false)
		return
	var t := Time.get_ticks_msec() / 1000.0 - t0
	draw_texture_rect(grad, Rect2(Vector2.ZERO, size), false)
	_beam(size.x * 0.28, sin(t * 0.45) * 0.24, size.y * 0.92, 110.0)
	_beam(size.x * 0.72, sin(t * 0.45 + 2.4) * 0.24, size.y * 0.92, 110.0)
	for d in dust:
		var p: float = fmod(d.p + t * d.sp, 1.0)
		var a: float = sin(p * PI) * 0.65
		draw_circle(Vector2(d.x * size.x + sin(t + d.x * 9.0) * 12.0, size.y * (1.05 - p * 1.1)), d.r, Color(0.95, 0.81, 0.53, a))

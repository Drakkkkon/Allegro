class_name EqBars
extends Control
## Золотой эквалайзер для заставки.
var n := 26
func _ready() -> void:
	custom_minimum_size = Vector2(0, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(_d: float) -> void:
	queue_redraw()
func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var w := size.x / n
	for i in n:
		var h := (0.15 + 0.85 * absf(sin(t * (1.3 + (i * 7 % 10) * 0.11) + i * 0.7))) * size.y
		draw_rect(Rect2(i * w + 2, size.y - h, w - 4, h), Color(0.48, 0.18, 0.16, 0.55 + 0.35 * h / size.y))

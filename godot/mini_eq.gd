extends Control
## Маленький золотой эквалайзер на карточках композиторов.
var t := randf() * 6.0

func _init() -> void:
	custom_minimum_size = Vector2(34, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	for i in 4:
		var h := 8.0 + 18.0 * (0.5 + 0.5 * sin(t * (2.2 + i * 0.7) + i * 1.7))
		draw_rect(Rect2(3 + i * 8, size.y * 0.5 + 13.0 - h, 5, h), Color(0.48, 0.18, 0.16, 0.9))

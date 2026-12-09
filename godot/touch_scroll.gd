class_name TouchScroll
extends Node
## Прокрутка пальцем: тянуть можно за что угодно (в том числе за кнопки и карточки), как в обычных приложениях.
## Узел перехватывает перетаскивание раньше интерфейса, сам двигает ScrollContainer под пальцем и после отпускания
## докручивает по инерции. Нажатие, превратившееся в прокрутку, кнопкой не считается (см. guard()).

const THRESHOLD := 14.0

static var dragged := false     ## палец ушёл дальше порога — это прокрутка, а не нажатие

var _sc: ScrollContainer = null
var _start := Vector2.ZERO
var _active := false
var _vel := 0.0
var _fling: ScrollContainer = null
var _index := -1
var _released_ms := 0
var _horiz := false
var _fling_h := false

## Обёртка для обработчика кнопки: прокрутка не должна его вызывать.
static func guard(cb: Callable) -> Callable:
	return func(): if not dragged: cb.call()

func _find(n: Node, p: Vector2, out: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is ScrollContainer and (n as Control).get_global_rect().has_point(p):
		out.append(n)
	elif n is Slider and (n as Control).get_global_rect().has_point(p):
		out.append(n)
	for c in n.get_children():
		_find(c, p, out)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if _index != -1 and e.index != _index:
				return
			dragged = false
			_active = false
			_fling = null
			_vel = 0.0
			_index = e.index
			_start = e.position
			var hits: Array = []
			_find(get_tree().root, e.position, hits)
			_sc = null
			if hits.size() > 0 and hits[-1] is ScrollContainer:
				_sc = hits[-1]
		elif e.index == _index:
			_index = -1
			_released_ms = Time.get_ticks_msec()
			if _active and _sc and absf(_vel) > 60.0:
				_fling = _sc
				_fling_h = _horiz
			_sc = null
			if _active:
				get_viewport().set_input_as_handled()
			_active = false
	elif e is InputEventScreenDrag and e.index == _index and _sc != null:
		var d: Vector2 = e.position - _start
		# лента, прокручиваемая только вбок (например, портреты композиторов)
		var horiz := _sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and _sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
		_horiz = horiz
		var main_d := d.x if horiz else d.y
		var cross_d := d.y if horiz else d.x
		if not _active:
			if absf(main_d) > THRESHOLD and absf(main_d) > absf(cross_d):
				_active = true
				dragged = true
			elif absf(cross_d) > THRESHOLD * 2.0:
				_sc = null     # жест поперёк прокрутки — не наш
				return
			else:
				return
		var rel: float = e.relative.x if horiz else e.relative.y
		if horiz:
			_sc.scroll_horizontal -= int(rel)
		else:
			_sc.scroll_vertical -= int(rel)
		var dt := maxf(get_process_delta_time(), 0.001)
		_vel = lerpf(_vel, -rel / dt, 0.4)
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	# клавиатурное/геймпадное нажатие кнопки не должно блокироваться старым флагом
	if dragged and _index == -1 and Time.get_ticks_msec() - _released_ms > 200:
		dragged = false
	if _fling == null:
		return
	if not is_instance_valid(_fling) or not _fling.is_visible_in_tree():
		_fling = null
		return
	var before := _fling.scroll_horizontal if _fling_h else _fling.scroll_vertical
	if _fling_h:
		_fling.scroll_horizontal = before + int(_vel * dt)
	else:
		_fling.scroll_vertical = before + int(_vel * dt)
	_vel *= pow(0.04, dt)    # затухание ~за секунду
	var after := _fling.scroll_horizontal if _fling_h else _fling.scroll_vertical
	if absf(_vel) < 30.0 or after == before:
		_fling = null

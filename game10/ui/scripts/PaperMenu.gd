class_name PaperMenu
extends Control
## 종이 위 메뉴 줄(일시정지 일지·확인 쪽지 공용). 파랑 등사 잉크 글자 + 고른 줄은 빨간 색연필 동그라미.
## 줄을 옮기면 동그라미가 0.14초에 쓱 그려짐(움직임 줄이기면 바로). 언리얼 초안 SAsaMenu 를 옮김.

signal picked(i: int)
signal back

var items: PackedStringArray = []
var disabled: Array[bool] = []
var font_size := 31
var line_h := 64.5
var ink := UiKit.BLUE
var sel := 0

var _sel_t := -10.0
var _tilt := 0.0
var _t := 0.0
var _circle: Texture2D


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_circle = UiKit.tex("red_circle.png")
	custom_minimum_size = Vector2(520, line_h * maxi(1, items.size()))
	size = custom_minimum_size


func set_items(list: PackedStringArray, off: Array[bool] = []) -> void:
	items = list
	disabled = off
	while disabled.size() < items.size():
		disabled.append(false)
	custom_minimum_size = Vector2(520, line_h * items.size())
	size = custom_minimum_size
	if disabled[sel]:
		_move(1)
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	if _t - _sel_t < 0.3:
		queue_redraw()


func _draw() -> void:
	var f := UiKit.serif()
	for i in items.size():
		var y := i * line_h
		var col := ink
		if disabled[i]:
			col.a = 0.35
		draw_string(f, Vector2(0, y + font_size), items[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		if i == sel and _circle:
			var w := f.get_string_size(items[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var a := _draw_a()
			var s := 0.9 + 0.1 * a
			var r := Rect2(Vector2(-22, y - 10), Vector2(w + 44, font_size + 26))
			var c := r.get_center()
			draw_set_transform(c, deg_to_rad(_tilt), Vector2(s, s))
			draw_texture_rect(_circle, Rect2(-r.size / 2, r.size), false, Color(1, 1, 1, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_a() -> float:
	if _less():
		return 1.0
	return clampf((_t - _sel_t) / 0.14, 0.0, 1.0)


func _set_sel(i: int) -> void:
	if i == sel:
		return
	sel = i
	_sel_t = _t
	_tilt = randf_range(-4.0, 3.0)    # 그릴 때마다 손 기울기 조금씩 다르게
	queue_redraw()


func _move(d: int) -> void:
	var i := sel
	for n in items.size():
		i = posmod(i + d, items.size())
		if not disabled[i]:
			_set_sel(i)
			return


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var i := int(e.position.y / line_h)
		if i >= 0 and i < items.size() and not disabled[i]:
			_set_sel(i)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := int(e.position.y / line_h)
		if i >= 0 and i < items.size() and not disabled[i]:
			_set_sel(i)
			picked.emit(i)
		accept_event()


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e.is_action_pressed("ui_down"):
		_move(1)
	elif e.is_action_pressed("ui_up"):
		_move(-1)
	elif e.is_action_pressed("ui_accept"):
		picked.emit(sel)
	elif e.is_action_pressed("ui_cancel") or (InputMap.has_action("menu") and e.is_action_pressed("menu")):
		back.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _less() -> bool:
	var s := get_node_or_null("/root/UiSettings")
	return s != null and s.less_motion

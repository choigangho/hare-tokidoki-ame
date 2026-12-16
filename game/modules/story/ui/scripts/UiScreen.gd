class_name UiScreen
extends Control
## 화면 하나의 바탕: 1920×1080 설계 좌표로 그리고(창 크기에 맞춰 늘임), 패드/키보드 따라 키 안내 그림을 바꿈.
## 자식 화면은 _paint() 에서 설계 좌표로 그리고, _key(e) 에서 입력을 받음(처리하면 true).

signal closed

const W := 1920.0
const H := 1080.0

static var using_pad := false     # 마지막 입력이 패드였나(키 안내 그림)

var t := 0.0


func _ready() -> void:
	UiKit.preload_all()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED    # 갱지 바둑판
	grab_focus()


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func sc() -> Vector2:
	return size / Vector2(W, H)


## 화면 좌표 → 설계 좌표
func design(p: Vector2) -> Vector2:
	return p / sc()


func _draw() -> void:
	if size.x < 2.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, sc())
	_paint()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint() -> void:
	pass


func _key(_e: InputEvent) -> bool:
	return false


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		using_pad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		using_pad = false


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_pressed():
		return
	if _key(e):
		get_viewport().set_input_as_handled()


func is_back(e: InputEvent) -> bool:
	return e.is_action_pressed("ui_cancel") or (InputMap.has_action("menu") and e.is_action_pressed("menu"))


# ── 그리기 도구(설계 좌표) ──

func text(s: String, pos: Vector2, font: Font, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(font, pos + Vector2(0, sz), s, align, width, sz, col)


func text_lines(s: String, pos: Vector2, font: Font, sz: int, col: Color, line := 1.3) -> void:
	var y := pos.y
	for ln in s.split("\n"):
		draw_string(font, Vector2(pos.x, y + sz), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		y += sz * line


func image(name: String, r: Rect2, mod := Color.WHITE) -> void:
	var tx := UiKit.tex(name)
	if tx:
		draw_texture_rect(tx, r, false, mod)


## 키 안내 한 묶음: [[행동, 글자], ...] 를 오른쪽 아래(right, bottom)부터 오른쪽 정렬로.
## 행동: confirm·back·reset·tab·lr·ud·pause·skip·raise·shutter·notebook
func hints(pairs: Array, right: float, bottom: float, col: Color) -> void:
	var f := UiKit.sans()
	var x := right
	for k in range(pairs.size() - 1, -1, -1):
		var act: String = pairs[k][0]
		var label: String = pairs[k][1]
		var lw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		x -= lw
		draw_string(f, Vector2(x, bottom), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)
		x -= 10
		var g := _glyph(act)
		if g:
			x -= 30
			draw_texture_rect(g, Rect2(x, bottom - 23, 30, 30), false, col)
		else:
			var key := _keytext(act)
			var kw := f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16
			x -= kw
			draw_rect(Rect2(x, bottom - 21, kw, 27), Color(col, 0.55), false, 1.2)
			draw_string(f, Vector2(x + 8, bottom - 2), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
		x -= 34


func _keytext(act: String) -> String:
	match act:
		"confirm": return "Enter"
		"back", "pause": return "Esc"
		"reset": return Input10.label("ui_reset") if InputMap.has_action("ui_reset") else "R"
		"tab": return "%s · %s" % [Input10.label("tab_prev"), Input10.label("tab_next")] if InputMap.has_action("tab_prev") else "Q · E"
		"lr": return "← →"
		"ud": return "↑ ↓"
		"notebook": return "Tab"
		"skip": return UiKit.t("UI_KEY_ANY", "아무 키")
	return act


func _glyph(act: String) -> Texture2D:
	var s := get_node_or_null("/root/UiSettings")
	var shape: bool = s != null and s.pad_glyphs == 1
	if not using_pad:
		match act:
			"raise": return UiKit.tex("glyphs/mouse_r.png")
			"shutter": return UiKit.tex("glyphs/mouse_l.png")
		return null
	var n := ""
	match act:
		"confirm", "skip": n = "ps_cross" if shape else "xb_a"
		"back": n = "ps_circle" if shape else "xb_b"
		"reset": n = "ps_square" if shape else "xb_x"
		"notebook": n = "ps_triangle" if shape else "xb_y"
		"tab": n = "ps_r1" if shape else "xb_rb"
		"raise": n = "ps_l2" if shape else "xb_lt"
		"shutter": n = "ps_r2" if shape else "xb_rt"
		"pause": n = "ps_options" if shape else "xb_menu"
		"lr": n = "dpad_lr"
		"ud": n = "dpad_ud"
	return UiKit.tex("glyphs/%s.png" % n) if n != "" else null

extends Control
## 시작 화면 「김 서린 창」 — docs/ui/UI_v10.md 3-1b, 움직이는 시안 tools/ui/web/title_fog.html.
##  · 바깥: 마을이 서 있으면 지학실 3층 창 눈의 진짜 3D 마을(TitleTown), 아직이면 정지 그림(town_texture)에서 1초에 걸쳐 넘어감.
##  · 유리 바깥면 빗방울: 작은 방울 260 + 가끔 흘러내리는 큰 방울(길의 작은 방울을 쓸어 먹음).
##  · 유리 안쪽 김: SubViewport(mask) 에 손바닥(마우스·오른쪽 스틱)·손가락 글씨·물줄기를 검게 칠해 지움, 매 프레임 조금씩 다시 서림(약 4초).
##  · 메뉴 = 손가락 글씨(FingerText). 고르면 덧쓰고 글자 밑에서 물이 주르륵, 누르면 손끝 자국.

signal picked(item: int)

enum Item { CONTINUE, NEW_GAME, CHAPTERS, SETTINGS, CREDITS, QUIT }

const W := 1920.0
const H := 1080.0
const ITEMS := [
	["UI_TITLE_CONTINUE", "이어 걷기"], ["UI_TITLE_NEW", "처음부터"], ["UI_TITLE_CHAPTERS", "장 고르기"],
	["UI_TITLE_SETTINGS", "설정"], ["UI_TITLE_CREDITS", "만든 사람들"], ["UI_TITLE_QUIT", "끝내기"]]
const FOG_BACK := 0.012          # 다시 서림(60 fps 기준 한 프레임에 1.2 %)
const PALM_R := 95.0
const UNSEL_V := 0.42            # 안 고른 줄은 덜 닦임(김 0.42)
const OFF_V := 0.78              # 못 고르는 줄(저장 없음)은 거의 서림

@export var town_texture: Texture2D

var enabled_items: Array[bool] = [true, true, true, true, true, true]
var sel := 0

var _t := 0.0
var _less := false
var _mask: SubViewport
var _painter: Node2D
var _glass: ColorRect
var _over: Control
var _mat: ShaderMaterial
var _palm_tex: Texture2D
var _drops_img: Image
var _drops_tex: ImageTexture
var _drops: Array[Vector3] = []          # x, y(px), r(px)
var _drops_dirty := true
var _runs: Array[Dictionary] = []
var _drips: Array[Dictionary] = []
var _press := {}                         # x, y, t
var _mouse := Vector2(W * 0.7, H * 0.5)
var _mouse_prev := _mouse
var _par := Vector2.ZERO
var _retrace := {"i": -1, "t": -9.0}
var _layout: Dictionary = {}             # key → {text, pos, size, start, dur}
var _first_frame := true
var _accepting := -1.0
var _rng := RandomNumberGenerator.new()
var town3d: TitleTown
var _live_k := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_less = _setting("less_motion", false)
	if town_texture == null:
		town_texture = UiKit.tex("title_town.jpg")
	_build()
	_layout_texts()
	_init_drops()
	grab_focus()


## 다시 보여 줄 때(일시정지 → 시작 화면으로): 김을 새로 채우고 글씨를 처음부터 씀.
func restart() -> void:
	_t = 0.0
	_first_frame = true
	_accepting = -1.0
	_drips.clear()
	_press = {}
	_less = _setting("less_motion", false)
	_layout_texts()
	_mask.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	grab_focus()


func set_save_state(has_play: bool, has_chapters: bool) -> void:
	enabled_items = [has_play, true, has_chapters, true, true, true]
	sel = 0 if has_play else 1


# ───────────────────────── 만들기 ─────────────────────────

func _build() -> void:
	_mask = SubViewport.new()
	_mask.size = Vector2i(int(W), int(H))
	_mask.transparent_bg = false
	_mask.disable_3d = true
	_mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mask.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	add_child(_mask)
	_painter = Node2D.new()
	_painter.draw.connect(_paint_mask)
	_mask.add_child(_painter)

	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.6, Color(1, 1, 1, 0.5))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_palm_tex = gt

	_glass = ColorRect.new()
	_glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://game10/ui/shaders/title_glass.gdshader")
	_mat.set_shader_parameter("town", _with_mips(town_texture))
	_mat.set_shader_parameter("mask", _mask.get_texture())
	_glass.material = _mat
	add_child(_glass)

	town3d = TitleTown.new()
	town3d.name = "TitleTown"
	add_child(town3d)
	_mat.set_shader_parameter("live", town3d.sharp_texture())
	_mat.set_shader_parameter("live_blur", town3d.blur_texture())
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree(): town3d.set_active(false))

	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_paint_over)
	add_child(_over)


## 김 흐림에 밉맵이 필요 — 가져온 텍스처를 그림으로 꺼내 밉맵을 만들어 다시 씌움.
func _with_mips(t: Texture2D) -> Texture2D:
	if t == null:
		return null
	var img := t.get_image()
	if img == null:
		return t
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _layout_texts() -> void:
	var lang := TranslationServer.get_locale().substr(0, 2)
	_layout.clear()
	if lang == "ja":
		_layout["title"] = {"text": "晴れ、ときどき雨", "pos": Vector2(150, 110), "size": 124.0, "start": 0.3, "dur": 1.8}
	else:
		_layout["title"] = {"text": "맑음, 때때로 비", "pos": Vector2(150, 96), "size": 156.0, "start": 0.3, "dur": 1.6}
		_layout["sub"] = {"text": "晴れ、ときどき雨", "pos": Vector2(160, 280), "size": 46.0, "start": 1.8, "dur": 0.9}
	for i in ITEMS.size():
		_layout["m%d" % i] = {"text": UiKit.t(ITEMS[i][0], ITEMS[i][1]), "pos": Vector2(166, 430 + i * 86), "size": 68.0,
			"start": 2.6 + i * 0.18, "dur": 0.55}


## 마우스가 닿는 줄: 글자 폭이 아니라 줄 띠 전체(왼쪽 120 ~ 760 px, 줄 간격 86).
func _row_at(p: Vector2) -> int:
	if p.x < 120.0 or p.x > 760.0:
		return -1
	var i := int(floor((p.y - 421.0) / 86.0))
	return i if i >= 0 and i < ITEMS.size() else -1


func _item_rect(i: int) -> Rect2:
	var o: Dictionary = _layout["m%d" % i]
	return Rect2(o.pos, Vector2(FingerText.width(o.text, o.size), o.size))


# ───────────────────────── 빗방울 ─────────────────────────

func _init_drops() -> void:
	_rng.seed = 418067
	_drops.clear()
	for i in 260:
		_drops.append(Vector3(_rng.randf() * W, _rng.randf() * H, pow(_rng.randf(), 2.2) * 7.0 + 1.4))
	_drops_img = Image.create(int(W / 2), int(H / 2), false, Image.FORMAT_RGBAH)
	_bake_drops()


## 붙어 있는 방울을 반 크기 그림에 구움(R,G = 가운데 uv, B = 자리, A = 반지름/16). 방울이 바뀔 때만.
func _bake_drops() -> void:
	_drops_img.fill(Color(0, 0, 0, 0))
	var sw := _drops_img.get_width()
	var sh := _drops_img.get_height()
	for d in _drops:
		var cx := d.x / 2.0
		var cy := d.y / 2.0
		var r := d.z / 2.0 * 1.15 + 1.0
		for y in range(maxi(0, int(cy - r)), mini(sh, int(cy + r) + 1)):
			for x in range(maxi(0, int(cx - r)), mini(sw, int(cx + r) + 1)):
				if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
					_drops_img.set_pixel(x, y, Color(d.x / W, d.y / H, 1.0, d.z / 16.0))
	_drops_img.generate_mipmaps()
	if _drops_tex == null:
		_drops_tex = ImageTexture.create_from_image(_drops_img)
		_mat.set_shader_parameter("drops", _drops_tex)
	else:
		_drops_tex.update(_drops_img)
	_drops_dirty = false


func _tick_rain(dt: float) -> void:
	var f := dt * 60.0
	if not _less and _rng.randf() < 0.025 * f and _runs.size() < 6:
		_runs.append({"x": _rng.randf_range(80, W - 80), "y": _rng.randf_range(-40, H * 0.4), "r": _rng.randf_range(5, 8.5), "v": 0.0})
	for r in _runs:
		r.v = minf(r.v + _rng.randf_range(-1, 3) * 0.12 * f, 5.5)
		if _rng.randf() < 0.04 * f:
			r.v = 0.2                                    # 멈칫멈칫
		r.y += r.v * f
		r.x += (sin(r.y * 0.045) * 0.5 + _rng.randf_range(-0.3, 0.3)) * f
		for k in _drops.size():
			var d := _drops[k]
			if absf(d.x - r.x) < r.r + d.z and absf(d.y - r.y) < r.r + d.z:
				_drops[k] = Vector3(_rng.randf() * W, _rng.randf() * H, d.z)
				r.r = minf(r.r + 0.08, 10.0)
				_drops_dirty = true
	_runs = _runs.filter(func(r: Dictionary) -> bool: return r.y < H + 40)
	var arr: Array[Vector4] = []
	for i in 6:
		if i < _runs.size():
			arr.append(Vector4(_runs[i].x / W, _runs[i].y / H, _runs[i].r, 1.0))
		else:
			arr.append(Vector4.ZERO)
	_mat.set_shader_parameter("runs", arr)
	if _drops_dirty and Engine.get_process_frames() % 6 == 0:
		_bake_drops()


# ───────────────────────── 매 프레임 ─────────────────────────

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	# 패드 오른쪽 스틱 = 손바닥
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if rs.length() > 0.2:
		_mouse = (_mouse + rs * 900.0 * dt).clamp(Vector2.ZERO, Vector2(W, H))
	var target := Vector2.ZERO if _less else Vector2((_mouse.x / W - 0.5) * -28.0, (_mouse.y / H - 0.5) * -16.0)
	_par = _par.lerp(target, 1.0 - pow(0.95, dt * 60.0))
	_mat.set_shader_parameter("par", _par / Vector2(W, H))
	# 3D 바깥: 마을이 서면 켜고 정지 그림에서 넘어감
	var live := town3d.ready_live()
	town3d.set_active(live)
	if live:
		_live_k = minf(_live_k + dt, 1.0)
		var look := Vector2(_mouse.x / W - 0.5, _mouse.y / H - 0.5) * 2.0
		town3d.tick(dt, look, _less)
	_mat.set_shader_parameter("live_k", _ease(_live_k))
	_tick_rain(dt)
	if _accepting >= 0.0 and _t >= _accepting:
		_accepting = -1.0
		picked.emit(sel)
	_painter.queue_redraw()
	_over.queue_redraw()


func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 2.2)


func _paint_mask() -> void:
	var ci := _painter
	var dt := get_process_delta_time()
	if _first_frame:
		ci.draw_rect(Rect2(0, 0, W, H), Color.WHITE)
		_first_frame = false
	else:
		ci.draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 1.0 - pow(1.0 - FOG_BACK, dt * 60.0)))
	# 손바닥: 움직일 때만, 아주 옅게 넓게
	var mv := _mouse.distance_to(_mouse_prev)
	if mv > 0.5:
		var steps := int(ceil(mv / 6.0))
		for i in steps:
			var p := _mouse_prev.lerp(_mouse, float(i) / steps)
			ci.draw_texture_rect(_palm_tex, Rect2(p - Vector2.ONE * PALM_R, Vector2.ONE * PALM_R * 2), false, Color(0, 0, 0, 0.035))
	_mouse_prev = _mouse
	# 손가락 글씨(매 프레임 다시 칠함 = 글자는 안 서림). 회색 값 = 그 자리 김 진하기
	for key: String in _layout:
		var o: Dictionary = _layout[key]
		var k := 1.0 if _less else _ease((_t - o.start) / o.dur)
		if k <= 0.0:
			continue
		var v := 0.0
		var i := -1
		if key.begins_with("m"):
			i = int(key.substr(1))
			v = 0.0 if i == sel else (UNSEL_V if enabled_items[i] else OFF_V)
		FingerText.draw(ci, o.text, o.pos, o.size, k, Color(v, v, v))
		if i == sel:   # 고른 줄: 손가락으로 한 번 더 덧씀(굵게, 0.5초)
			var rk := _ease((_t - _retrace.t) / 0.5) if _retrace.i == i else 1.0
			FingerText.draw(ci, o.text, o.pos, o.size, minf(k, rk), Color.BLACK, 1.35)
	# 누른 자국: 손끝 하나
	if not _press.is_empty():
		var u := _ease((_t - _press.t) / 0.35)
		var r := 16.0 * u + 4.0
		ci.draw_texture_rect(_palm_tex, Rect2(Vector2(_press.x, _press.y) - Vector2.ONE * r, Vector2.ONE * r * 2), false, Color(0, 0, 0, 0.85))
		if _t - _press.t > 0.4:
			_press = {}
	# 물줄기: 새로 흐른 만큼만 닦음 → 지난 물길은 몇 초 뒤 다시 김이 덮음
	var f := dt * 60.0
	for d in _drips:
		if d.y >= d.end:
			continue
		var o := Vector2(d.x, d.y)
		d.v = minf(d.v + 0.12 * f, 2.6)
		if _rng.randf() < 0.05 * f:
			d.v *= 0.2
		d.y += d.v * f
		d.x += _rng.randf_range(-0.15, 0.15)
		var w: float = d.w * (1.0 - 0.35 * (d.y - d.y0) / (d.end - d.y0))
		ci.draw_line(o, Vector2(d.x, d.y), Color.BLACK, w, true)


func _paint_over() -> void:
	if size.x < 2.0:
		return
	var sc := size / Vector2(W, H)
	# 물줄기 끝 반짝
	for d in _drips:
		if d.y < d.end:
			_over.draw_circle(Vector2(d.x - 1.5, d.y - 1.5) * sc, d.w * 0.35 * sc.x, Color(1, 1, 1, 0.55))
	# 손끝 표시(커서 대신): 작고 흐린 원
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
		_over.draw_arc(_mouse * sc, 9.0 * sc.x, 0, TAU, 32, Color(1, 1, 1, 0.55), 1.5, true)
	# 키 안내
	var hint := UiKit.t("UI_HINT_TITLE", "↑↓  고르기      Enter  정하기")
	_over.draw_string(UiKit.sans(true), Vector2(W - 330, H - 46) * sc, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * sc.y), Color(0.157, 0.188, 0.22, 0.55))


# ───────────────────────── 입력 ─────────────────────────

func _choose(i: int) -> void:
	if i == sel or not enabled_items[i]:
		return
	sel = i
	_retrace = {"i": i, "t": _t}
	if _less:
		return
	var b := _item_rect(i)
	var n := 1 + int(_rng.randf() < 0.5)        # 덧쓴 글자 밑에서 물이 모여 한두 줄
	for k in n:
		var y0 := b.position.y + b.size.y * 0.92
		_drips.append({"x": b.position.x + _rng.randf_range(0.15, 0.85) * b.size.x, "y": y0, "y0": y0, "v": 0.0,
			"w": _rng.randf_range(2.4, 3.4), "end": y0 + _rng.randf_range(26, 58)})
	while _drips.size() > 14:
		_drips.pop_front()


func _move(dir: int) -> void:
	var i := sel
	for n in ITEMS.size():
		i = posmod(i + dir, ITEMS.size())
		if enabled_items[i]:
			_choose(i)
			return


func _accept() -> void:
	if _accepting >= 0.0:
		return
	var b := _item_rect(sel)
	_press = {"x": b.end.x + 30.0, "y": b.position.y + b.size.y * 0.5, "t": _t}
	_accepting = _t + 0.35


func _to_design(p: Vector2) -> Vector2:
	return p / size * Vector2(W, H)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = _to_design(e.position)
		var i := _row_at(_mouse)
		if i >= 0:
			_choose(i)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p := _to_design(e.position)
		_press = {"x": p.x, "y": p.y, "t": _t}
		var i := _row_at(p)
		if i >= 0 and enabled_items[i]:
			_choose(i)
			_accepting = _t + 0.35
		accept_event()


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e.is_action_pressed("ui_down"):
		_move(1)
	elif e.is_action_pressed("ui_up"):
		_move(-1)
	elif e.is_action_pressed("ui_accept"):
		_accept()
	else:
		return
	get_viewport().set_input_as_handled()


func _setting(key: String, def: Variant) -> Variant:
	var s := get_node_or_null("/root/UiSettings")
	return s.get(key) if s else def

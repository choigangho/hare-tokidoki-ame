extends UiScreen
## 설정 — 학교 프린트 같은 갱지 위 파랑 잉크. 탭 다섯(화면·소리·조작·자막·언어·걷기 영상), 오른쪽에 연필 메모. UI_v10.md 3-3.
## 값은 UiSettings 에 바로 넣고(set_value) 닫을 때 저장·적용.

var _tabs: Array = []        # [[이름, [줄...]], ...]  줄 = {label, key, choices[] | slider, note, map}
var _tab := 0
var _row := 0


func _ready() -> void:
	super()
	_build()


func _s() -> Node:
	return get_node("/root/UiSettings")


func _build() -> void:
	var T := func(k: String, ko: String) -> String: return UiKit.t(k, ko)
	var onoff := [T.call("UI_OFF", "끔"), T.call("UI_ON", "켬")]
	var res := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
	_tabs = [
		[T.call("UI_SET_TAB_SCREEN", "화면"), [
			{"label": T.call("UI_SET_QUALITY", "화질"), "key": "quality",
				"choices": [T.call("UI_SET_Q0", "가벼움"), T.call("UI_SET_Q1", "보통"), T.call("UI_SET_Q2", "높음")],
				"note": T.call("UI_SET_Q_NOTE", "화질 「높음」은 비 반사와 먼 그림자를 켭니다.\n느리면 「보통」으로 내려 주세요.")},
			{"label": T.call("UI_SET_RES", "해상도"), "key": "resolution", "map": res,
				"choices": res.map(func(r: Vector2i) -> String: return "%d × %d" % [r.x, r.y])},
			{"label": T.call("UI_SET_MODE", "화면 모드"), "key": "window_mode",
				"choices": [T.call("UI_SET_M0", "전체 화면"), T.call("UI_SET_M1", "전체 화면(창)"), T.call("UI_SET_M2", "창")]},
			{"label": T.call("UI_SET_FPS", "프레임 제한"), "key": "frame_limit", "map": [30, 60, 120, 0],
				"choices": ["30", "60", "120", T.call("UI_SET_NOLIMIT", "없음")]},
			{"label": T.call("UI_SET_VSYNC", "수직 동기화"), "key": "vsync", "choices": onoff, "bool": true},
			{"label": T.call("UI_SET_BRIGHT", "밝기"), "key": "brightness", "slider": true},
			{"label": T.call("UI_SET_FOV", "시야각"), "key": "fov", "slider": true, "lo": 60.0, "hi": 100.0, "fmt": "%d°"},
			{"label": T.call("UI_SET_BOB", "걸을 때 화면 흔들림"), "key": "head_bob",
				"choices": [T.call("UI_OFF", "끔"), T.call("UI_SET_B1", "약하게"), T.call("UI_SET_B2", "보통")]},
			{"label": T.call("UI_SET_LESSMOTION", "움직임 줄이기"), "key": "less_motion", "choices": onoff, "bool": true,
				"note": T.call("UI_SET_LESSMOTION_NOTE", "카메라 반동, 레버 흔들림,\n메뉴 움직임을 끕니다.")},
			{"label": T.call("UI_SET_LESSFLASH", "번쩍임 줄이기"), "key": "less_flash", "choices": onoff, "bool": true,
				"note": T.call("UI_SET_LESSFLASH_NOTE", "불꽃놀이와 전철 불빛을\n부드럽게 합니다.")}]],
		[T.call("UI_SET_TAB_SOUND", "소리"), [
			{"label": T.call("UI_SET_VMASTER", "전체 소리"), "key": "vol_master", "slider": true},
			{"label": T.call("UI_SET_VMUSIC", "음악"), "key": "vol_music", "slider": true},
			{"label": T.call("UI_SET_VAMB", "빗소리·동네 소리"), "key": "vol_ambient", "slider": true}]],
		[T.call("UI_SET_TAB_CONTROL", "조작"), [
			{"label": T.call("UI_SET_SENS", "마우스 감도"), "key": "mouse_sens", "slider": true},
			{"label": T.call("UI_SET_PADSENS", "패드 감도"), "key": "pad_sens", "slider": true},
			{"label": T.call("UI_SET_PADDZ", "스틱 데드존"), "key": "pad_deadzone", "slider": true, "lo": 0.05, "hi": 0.4,
				"note": T.call("UI_SET_PADDZ_NOTE", "스틱을 가만히 둬도 화면이\n흘러가면 올리세요.")},
			{"label": T.call("UI_SET_INVY", "위아래 뒤집기"), "key": "invert_y", "choices": onoff, "bool": true},
			{"label": T.call("UI_SET_FINDER", "파인더 들기"), "key": "finder_hold", "bool": true,
				"choices": [T.call("UI_SET_FH0", "누를 때마다"), T.call("UI_SET_FH1", "누르고 있는 동안")]},
			{"label": T.call("UI_SET_RUMBLE", "패드 진동"), "key": "rumble", "choices": onoff, "bool": true},
			{"label": T.call("UI_SET_GLYPHS", "패드 버튼 모양"), "key": "pad_glyphs", "choices": ["A · B · X · Y", "✕ · ○ · □ · △"],
				"note": T.call("UI_SET_GLYPHS_NOTE", "키 안내 그림만 바뀝니다.\n스팀 덱은 A·B·X·Y.")}]],
		[T.call("UI_SET_TAB_SUB", "자막·언어"), [
			{"label": T.call("UI_SET_LANG", "언어"), "key": "language", "map": ["ko", "ja", "en"], "choices": ["한국어", "日本語", "English"],
				"note": T.call("UI_SET_LANG_NOTE", "일본어·영어는 번역 중입니다.")},
			{"label": T.call("UI_SET_SUBSIZE", "자막 크기"), "key": "sub_size",
				"choices": [T.call("UI_SET_S0", "작게"), T.call("UI_SET_B2", "보통"), T.call("UI_SET_S2", "크게")]},
			{"label": T.call("UI_SET_SUBBACK", "자막 뒤 띠"), "key": "sub_back", "choices": onoff, "bool": true}]],
		[T.call("UI_SET_TAB_WALK", "걷기 영상"), [
			{"label": T.call("UI_SET_WALK", "걷기 영상 모드"), "key": "walk_video", "choices": onoff, "bool": true,
				"note": T.call("UI_SET_WALK_NOTE", "목표·키 안내·저장 표시를 숨깁니다.\n녹화·방송할 때 쓰세요.")},
			{"label": T.call("UI_SET_WALKSUBS", "걷기 영상 모드에서 자막"), "key": "walk_video_subs", "choices": onoff, "bool": true}]]]


func _rows() -> Array:
	return _tabs[_tab][1]


func _index(r: Dictionary) -> int:
	var v: Variant = _s().get(r.key)
	if r.get("bool", false):
		return 1 if v else 0
	if r.has("map"):
		return maxi(0, (r.map as Array).find(v))
	return int(v)


func _frac(r: Dictionary) -> float:
	var v: float = _s().get(r.key)
	return (v - r.get("lo", 0.0)) / (r.get("hi", 1.0) - r.get("lo", 0.0))


func _change(d: int) -> void:
	var r: Dictionary = _rows()[_row]
	if r.get("slider", false):
		var f := clampf(_frac(r) + d * 0.05, 0.0, 1.0)
		var v: float = r.get("lo", 0.0) + f * (r.get("hi", 1.0) - r.get("lo", 0.0))
		_s().set_value(r.key, roundf(v) if r.has("fmt") else v)
		return
	var n: int = (r.choices as Array).size()
	var i := posmod(_index(r) + d, n)
	var v: Variant = i
	if r.get("bool", false):
		v = i == 1
	elif r.has("map"):
		v = r.map[i]
	_s().set_value(r.key, v)


func _reset() -> void:
	var keep: Vector2i = _s().resolution
	var fresh: Node = load("res://game10/ui/scripts/UiSettings.gd").new()
	for k: String in fresh.KEYS:
		if k != "resolution":
			_s().set(k, fresh.get(k))
	fresh.free()
	_s().set_value("resolution", keep)


func _key(e: InputEvent) -> bool:
	var n := _rows().size()
	if e.is_action_pressed("ui_up"): _row = posmod(_row - 1, n)
	elif e.is_action_pressed("ui_down"): _row = posmod(_row + 1, n)
	elif e.is_action_pressed("ui_left"): _change(-1)
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("ui_accept"): _change(1)
	elif e is InputEventKey and e.keycode == KEY_Q or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER:
		_tab = posmod(_tab - 1, _tabs.size()); _row = 0
	elif e is InputEventKey and e.keycode == KEY_E or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_RIGHT_SHOULDER:
		_tab = posmod(_tab + 1, _tabs.size()); _row = 0
	elif e is InputEventKey and e.keycode == KEY_R or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_X:
		_reset()
	elif is_back(e):
		_s().save_settings()
		_s().apply_engine()
		closed.emit()
	else:
		return false
	return true


func _gui_input(e: InputEvent) -> void:
	var p := design(e.position) if e is InputEventMouse else Vector2.ZERO
	if e is InputEventMouseMotion:
		var i := int((p.y - 260.0) / 66.0)
		if p.x > 190 and p.x < 1250 and i >= 0 and i < _rows().size():
			_row = i
	elif e is InputEventMouseButton and e.pressed:
		if p.y > 130 and p.y < 190:   # 탭 줄
			var x := 190.0
			for k in _tabs.size():
				var w := UiKit.serif().get_string_size(_tabs[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
				if p.x >= x and p.x <= x + w:
					_tab = k; _row = 0
				x += w + 46
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_change(1)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_change(-1)
		accept_event()


func _paint() -> void:
	var fg := UiKit.BLUE
	draw_rect(Rect2(0, 0, W, H), Color(0.08, 0.095, 0.11, 0.2))
	var paper := UiKit.tex("paper.png")
	if paper:
		draw_texture_rect(paper, Rect2(110, 110, W - 220, 770), true)
	# 탭
	var x := 190.0
	for k in _tabs.size():
		var name: String = _tabs[k][0]
		var w := UiKit.serif().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		text(name, Vector2(x, 130), UiKit.serif(), 26, Color(fg, 1.0 if k == _tab else 0.5))
		if k == _tab:
			draw_rect(Rect2(x, 188, w, 2), UiKit.RED)
		x += w + 46
	draw_rect(Rect2(190, 206, W - 380, 1), Color(fg, 0.18))
	# 줄
	var rows := _rows()
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y := 260.0 + i * 66.0
		if i == _row:
			draw_rect(Rect2(190, y, 1060, 66), Color(UiKit.RED, 0.07))
		text(r.label, Vector2(212, y + 20), UiKit.sans(), 21, fg)
		if r.get("slider", false):
			var f := clampf(_frac(r), 0.0, 1.0)
			draw_rect(Rect2(860, y + 32, 280, 3), Color(fg, 0.22))
			draw_rect(Rect2(860, y + 32, 280 * f, 3), UiKit.RED)
			if r.has("fmt"):
				text(r.fmt % int(_s().get(r.key)), Vector2(1162, y + 20), UiKit.sans(true), 21, fg)
		else:
			var v: String = r.choices[clampi(_index(r), 0, (r.choices as Array).size() - 1)]
			var vw := UiKit.sans(true).get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			text("◀", Vector2(1228 - vw - 60, y + 22), UiKit.sans(), 16, Color(fg, 0.45))
			text(v, Vector2(1228 - vw - 22, y + 20), UiKit.sans(true), 21, fg)
			text("▶", Vector2(1228, y + 22), UiKit.sans(), 16, Color(fg, 0.45))
	# 연필 메모
	var note: String = rows[_row].get("note", "")
	text_lines(note, Vector2(1330, 300), UiKit.hand(), 31, Color(UiKit.INK, 0.85))
	hints([["tab", UiKit.t("UI_HINT_TAB", "탭")], ["lr", UiKit.t("UI_HINT_CHANGE", "바꾸기")],
		["back", UiKit.t("UI_HINT_BACK", "뒤로")], ["reset", UiKit.t("UI_HINT_RESET", "기본값")]], W - 120, H - 40, UiKit.LIGHT)

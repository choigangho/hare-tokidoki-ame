extends CanvasLayer
## 메뉴 묶음(그룹 「ui_menus」). 감독이 show_title()/show_pause() 를 부름. UI_v10.md 3절.
## 감독(Director10.shared)에 바라는 것(없으면 건너뜀):
##   jump_chapter(i) · chapters(배열: {id, title, date, era}) · pause_info() → {title, era, frame}
##   continue_game()(없으면 그냥 시작 화면만 닫음 — 감독은 시작 화면 전에 이미 장을 시작해 둠) · open_notebook()
## 화면 순서: 시작 화면(김 서린 창) → 설정/장 고르기/만든 사람들/확인 쪽지는 그 위에 겹침.

signal title_closed
signal pause_closed

const S := "res://modules/story/ui/scripts/"

var _title: Control
var _stack: Array[Control] = []
var _pause: Control
var _save_t := -10.0
var _ind: Control
var _boot: Control             # 켤 때 마을 불러오는 동안의 진행 화면(LoadingScreen.boot)
var _boot_t := 0.0
var _boot_p := 0.0
var _boot_done := -1.0


func _ready() -> void:
	UiKit.preload_all()
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_menus")
	_ind = Control.new()
	_ind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ind.draw.connect(_draw_indicator)
	add_child(_ind)
	var sv := get_node_or_null("/root/UiMeta")
	if sv:
		sv.saved.connect(func() -> void: _save_t = 0.0)
	if _town() != null and not _town_ready():
		_boot = load(S + "LoadingScreen.gd").new()
		_boot.boot = true
		_boot.progress = 0.0
		add_child(_boot)


func _process(dt: float) -> void:
	_attach_camera()
	_tick_boot(dt)
	if _save_t >= 0.0 and _save_t < 2.4:
		_save_t += dt
		_ind.queue_redraw()


# ───────────────────────── 켤 때 진행 줄 ─────────────────────────

func _town() -> Object:
	if not ResourceLoader.exists("res://modules/story/Town10.gd"):
		return null
	var t: Variant = (load("res://modules/story/Town10.gd") as Script).get("shared")
	return t if t != null and is_instance_valid(t) else null


func _town_ready() -> bool:
	var t := _town()
	return t != null and (t.get("report") as Dictionary).has("ms")


## 진행: 마을이 progress(0~1)를 알려 주면 그 값, 없으면 지난번 걸린 시간으로 어림(95 % 에서 멈춰 기다림). 줄은 뒤로 안 감.
func _tick_boot(dt: float) -> void:
	if _boot == null:
		return
	_boot_t += dt
	var sv := get_node_or_null("/root/UiMeta")
	var expect: float = float(sv.meta.get("load_s", 25.0)) if sv else 25.0
	var want := 0.95 * (1.0 - exp(-_boot_t / maxf(expect * 0.45, 1.0)))
	var t := _town()
	var rp: Variant = t.get("progress") if t else null
	if rp is float:
		want = maxf(want * 0.3, float(rp) * 0.98)
	if _town_ready():
		want = 1.0
		if _boot_done < 0.0:
			_boot_done = _boot_t
			if sv:
				sv.meta["load_s"] = _boot_t
				sv.call("_write", sv.META, sv.meta)
	_boot_p = maxf(_boot_p, lerpf(_boot_p, want, 1.0 - pow(0.02, dt)))
	_boot.progress = _boot_p
	if _boot_done >= 0.0 and _boot_t > _boot_done + 0.3:
		_boot.fade = clampf(1.0 - (_boot_t - _boot_done - 0.3) / 0.4, 0.0, 1.0)
		if _boot.fade <= 0.0:
			_boot.queue_free()
			_boot = null


## 플레이어가 생기면 필름 카메라를 플레이어 카메라 밑에 붙임(감독은 그룹 film_camera 로 찾음).
func _attach_camera() -> void:
	if get_tree().get_first_node_in_group("film_camera") != null or UiKit.player() == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		cam.add_child(load(S + "FilmCamera.gd").new())


## 저장 표시: 오른쪽 아래 우산 2초(걷기 영상 모드면 안 보임).
func _draw_indicator() -> void:
	var us := get_node_or_null("/root/UiSettings")
	if _save_t < 0.0 or _save_t > 2.2 or (us and us.walk_video):
		return
	var a := clampf(minf(_save_t / 0.25, (2.2 - _save_t) / 0.5), 0.0, 1.0)
	LoadingScreen.umbrella(_ind, Vector2(1920 - 104, 1080 - 66), _save_t, Color(UiKit.LIGHT, 0.8 * a))


func _director() -> Object:
	return UiKit.director()


func _call(method: String, args := []) -> Variant:
	var d := _director()
	if d and d.has_method(method):
		return d.callv(method, args)
	return null


# ───────────────────────── 시작 화면 ─────────────────────────

func show_title() -> void:
	_close_all()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN     # 손끝 동그라미가 커서 대신
	if _title == null:
		_title = load(S + "TitleFog.gd").new()
		_title.process_mode = Node.PROCESS_MODE_ALWAYS
		_title.picked.connect(_on_title)
		add_child(_title)
		move_child(_title, 0)
	else:
		_title.show()
		_title.restart()
	var sv := get_node_or_null("/root/UiMeta")
	var has_play: bool = sv != null and sv.has_play()
	var has_ch: bool = sv != null and not (sv.meta.chapters_seen as Array).is_empty()
	_title.set_save_state(has_play, has_ch)


func _hide_title() -> void:
	if _title:
		_title.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	title_closed.emit()


func _on_title(item: int) -> void:
	match item:
		0:   # 이어 걷기
			_hide_title()
			var d := _director()
			if d and d.has_method("continue_game"):
				d.continue_game()
			else:
				var sv := get_node_or_null("/root/UiMeta")
				if sv: sv.load_play(d)
		1:   # 처음부터
			var sv := get_node_or_null("/root/UiMeta")
			if sv and sv.has_play():
				_confirm(UiKit.t("UI_CONFIRM_NEW", "처음부터 걸을까요?"), UiKit.t("UI_CONFIRM_NEW_D", "이어 걷던 자리는 지워집니다."), func(yes: bool) -> void:
					if yes: _start_new())
			else:
				_start_new()
		2: _open_chapters()
		3: _open_settings()
		4: _open_credits()
		5: _confirm(UiKit.t("UI_CONFIRM_QUIT", "끝낼까요?"), "", func(yes: bool) -> void:
				if yes: get_tree().quit())


func _start_new() -> void:
	var sv := get_node_or_null("/root/UiMeta")
	if sv: sv.clear_play()
	_hide_title()
	_call("jump_chapter", [0])


# ───────────────────────── 일시정지 ─────────────────────────

func show_pause() -> void:
	if _pause != null or (_title and _title.visible):
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause = load(S + "PauseScreen.gd").new()
	var info := _pause_info()
	_pause.chapter_title = info.get("title", "")
	_pause.era = info.get("era", "")
	_pause.frame = int(info.get("frame", 0))
	_pause.picked.connect(_on_pause)
	add_child(_pause)


func close_pause() -> void:
	if _pause:
		_pause.queue_free()
		_pause = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pause_closed.emit()


func _on_pause(item: int) -> void:
	match item:
		0: close_pause()
		1:
			close_pause()
			_call("open_notebook")
		2: close_pause()       # 사진 보기: 2026 필름은 현상 안 함 — 감독이 따로 만들면 여기서 부름
		3: _open_settings()
		4: _confirm(UiKit.t("UI_CONFIRM_RESTART", "이 장을 처음부터 걸을까요?"), "", func(yes: bool) -> void:
				if yes:
					close_pause()
					_call("jump_chapter", [int(_pause_info().get("index", 0))]))
		5: _confirm(UiKit.t("UI_CONFIRM_TITLE", "시작 화면으로 갈까요?"), UiKit.t("UI_CONFIRM_TITLE_D", "마지막으로 저장한 자리부터 이어 걸을 수 있어요."), func(yes: bool) -> void:
				if yes:
					close_pause()
					show_title())


## 일시정지 일지에 적을 것. 감독에 pause_info() 가 없으면 Director10 의 chap·chapter_title·chapters 로 만듦.
func _pause_info() -> Dictionary:
	var v: Variant = _call("pause_info")
	if v is Dictionary:
		return v
	var d := _director()
	var out := {"title": "", "era": "", "frame": 0, "index": 0}
	if d:
		var i := int(d.get("chap")) if d.get("chap") != null else 0
		out.index = maxi(i, 0)
		out.title = str(d.get("chapter_title")) if d.get("chapter_title") != null else ""
		var list: Variant = d.get("chapters")
		if list is Array and i >= 0 and i < (list as Array).size() and list[i] is Dictionary:
			var c: Dictionary = list[i]
			var era := int(c.get("era", 2026))
			var cid := str(c.get("id", ""))
			var n := cid.substr(1).to_int() if cid.begins_with("c") else i
			out.era = "%d · %s" % [era, UiKit.t("UI_PAUSE_CH", "%d장") % n] if n > 0 else str(era)
			if c.has("date"):
				out.era = "%s · %s" % [str(c.date), out.era]
			var fc := get_tree().get_first_node_in_group("film_camera")
			if fc and era < 2030 and fc.film_loaded:
				out.frame = 37 - int(fc.left)
	return out


# ───────────────────────── 겹치는 화면 ─────────────────────────

func _push(c: Control) -> Control:
	add_child(c)
	_stack.append(c)
	if c.has_signal("closed"):
		c.closed.connect(func() -> void: _pop(c))
	return c


func _pop(c: Control) -> void:
	_stack.erase(c)
	c.queue_free()
	var top: Control = _stack.back() if not _stack.is_empty() else (_pause if _pause else _title)
	if top:
		top.grab_focus()


func _close_all() -> void:
	for c in _stack:
		c.queue_free()
	_stack.clear()
	if _pause:
		_pause.queue_free()
		_pause = null


func _confirm(q: String, detail: String, then: Callable) -> void:
	var c: Control = load(S + "ConfirmSlip.gd").new()
	c.question = q
	c.detail = detail
	c.answered.connect(func(yes: bool) -> void:
		_pop(c)
		then.call(yes))
	_push(c)


func _open_settings() -> void:
	_push(load(S + "SettingsScreen.gd").new())


func _open_credits() -> void:
	var c: Control = _push(load(S + "CreditsRoll.gd").new())
	c.done.connect(func() -> void: _pop(c))


func _open_chapters() -> void:
	var c: Control = load(S + "ChapterAlbum.gd").new()
	var sv := get_node_or_null("/root/UiMeta")
	var seen: Array = sv.meta.chapters_seen if sv else []
	var list: Variant = _director().get("chapters") if _director() else null
	var cards: Array = []
	var jump: Array[int] = []          # 카드 → 감독 chapters 번호(머리말 c0 은 앨범에 없음 — 「처음부터」로만)
	if list is Array:
		for i in (list as Array).size():
			var ch: Dictionary = list[i] if list[i] is Dictionary else {}
			var id: String = str(ch.get("id", "c%d" % (i + 1)))
			var n := id.substr(1).to_int() if id.begins_with("c") else i + 1
			if n <= 0 or cards.size() >= 7:
				continue
			var era := int(ch.get("era", 2036 if str(ch.get("date", "")).begins_with("2036") else 2026))
			var title := str(ch.get("title", ""))
			var rx := RegEx.create_from_string("^\\d+장\\s*")       # 장면표 제목 「1장 마지막 개방일」 → 번호는 카드 숫자로
			title = rx.sub(title, "")
			cards.append({"number": "終" if n >= 7 else str(n), "title": title, "date": str(ch.get("date", "")),
				"is2036": era >= 2030, "open": seen.has(id)})
			jump.append(i)
	c.cards = cards
	c.picked.connect(func(k: int) -> void:
		_close_all()
		_hide_title()
		_call("jump_chapter", [jump[k] if k < jump.size() else k]))
	_push(c)

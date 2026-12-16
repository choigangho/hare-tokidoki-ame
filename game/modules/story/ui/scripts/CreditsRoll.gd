extends UiScreen
## 만든 사람들 — 갱지 위로 천천히 올라감(1초에 52 px, 누르고 있으면 260 px). textures/credits_<언어>.txt.
## 줄 규칙: 「@logo」 = 로고 그림, 「# 제목」 = 빨간 작은 제목, 빈 줄 = 간격 40.

signal done

var _lines: PackedStringArray = []
var _y := 0.0
var _height := 0.0
var _done := false


func _ready() -> void:
	super()
	var lang := "ko"
	var s := get_node_or_null("/root/UiSettings")
	if s: lang = s.language
	var p := UiKit.TEX + "credits_%s.txt" % lang
	if not FileAccess.file_exists(p): p = UiKit.TEX + "credits_ko.txt"
	_lines = FileAccess.get_file_as_string(p).split("\n")
	for l in _lines:
		_height += _line_h(l)


func _line_h(l: String) -> float:
	if l.strip_edges() == "": return 40.0
	if l.begins_with("@logo"): return 156.0
	if l.begins_with("# "): return 17.0 + 36.0
	return 26.0 + 8.0 + 4.0


func _process(dt: float) -> void:
	super(dt)
	var fast := Input.is_anything_pressed() and not Input.is_action_pressed("ui_cancel")
	_y += dt * (260.0 if fast else 52.0)
	if not _done and _y > _height + H * 0.55:
		_done = true
		done.emit()


func _paint() -> void:
	var paper := UiKit.tex("paper.png")
	if paper:
		draw_texture_rect(paper, Rect2(0, 0, W, H), true)
	else:
		draw_rect(Rect2(0, 0, W, H), UiKit.PAPER)
	var y := H - _y
	for l in _lines:
		var h := _line_h(l)
		if y > -200 and y < H + 50 and l.strip_edges() != "":
			if l.begins_with("@logo"):
				image("logo_ko_ink.png", Rect2((W - 520) / 2, y, 520, 126))
			elif l.begins_with("# "):
				text(l.substr(2), Vector2(0, y + 18), UiKit.sans(true), 17, UiKit.RED, HORIZONTAL_ALIGNMENT_CENTER, W)
			else:
				text(l, Vector2(0, y + 4), UiKit.serif(), 26, UiKit.BLUE, HORIZONTAL_ALIGNMENT_CENTER, W)
		y += h
	hints([["skip", UiKit.t("UI_CR_FAST", "누르고 있으면 빨리")], ["back", UiKit.t("UI_CR_CLOSE", "닫기")]], W - 80, H - 48, UiKit.INK)


func _key(e: InputEvent) -> bool:
	if is_back(e):
		closed.emit()
		return true
	return false

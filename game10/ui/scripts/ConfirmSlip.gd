extends UiScreen
## 확인 쪽지 — 찢은 공책 한 장(confirm_slip.png 640×360), 1.4° 기울고 위에서 살짝 내려앉음. 기본은 「아니오」. UI_v10.md 3-4.

signal answered(yes: bool)

var question := ""
var detail := ""
var yes_text := ""
var no_text := ""
var _sel := 1


func _ready() -> void:
	super()
	if yes_text == "": yes_text = UiKit.t("UI_YES", "예")
	if no_text == "": no_text = UiKit.t("UI_NO", "아니오")


func _ease(d: float) -> float:
	var s := get_node_or_null("/root/UiSettings")
	if s and s.less_motion: return 1.0
	var x := clampf(t / d, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _choice_rect(i: int) -> Rect2:
	var f := UiKit.serif()
	var wy := f.get_string_size(yes_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var wn := f.get_string_size(no_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var right := 640.0 - 56.0
	if i == 1: return Rect2(right - wn - 26, 360 - 40 - 52, wn + 52, 52)
	return Rect2(right - wn - 52 - 24 - wy - 26, 360 - 40 - 52, wy + 52, 52)


func _slip_origin() -> Vector2:
	return Vector2((W - 640) / 2, (H - 360) / 2 - 18 * (1.0 - _ease(0.22)))


func _paint() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.06, 0.07, 0.28))
	var o := _slip_origin()
	var a := _ease(0.16)
	# 쪽지 가운데를 축으로 1.4° 기울임(설계 좌표 → 화면)
	draw_set_transform_matrix(Transform2D(0.0, sc(), 0.0, Vector2.ZERO) * Transform2D(deg_to_rad(1.4), o + Vector2(320, 180)) * Transform2D(0.0, Vector2(-320, -180)))
	image("confirm_slip.png", Rect2(0, 0, 640, 360), Color(1, 1, 1, a))
	draw_string(UiKit.serif(), Vector2(64, 62 + 32), question, HORIZONTAL_ALIGNMENT_LEFT, 520, 32, Color(UiKit.BLUE, a))
	text_lines(detail, Vector2(64, 120), UiKit.sans(), 18, Color(UiKit.BLUE, 0.75 * a))
	var circle := UiKit.tex("red_circle.png")
	for i in 2:
		var r := _choice_rect(i)
		if i == _sel and circle:
			draw_texture_rect(circle, r.grow_individual(0, 4, 4, 4), false, Color(1, 1, 1, a))
		text(yes_text if i == 0 else no_text, r.position + Vector2(26, 8), UiKit.serif(), 28, Color(UiKit.BLUE, a))


func _key(e: InputEvent) -> bool:
	if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"): _sel = 1 - _sel
	elif e.is_action_pressed("ui_accept"): answered.emit(_sel == 0)
	elif is_back(e): answered.emit(false)
	return true   # 쪽지가 떠 있는 동안 밑으로 새지 않게


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var p := design(e.position) - _slip_origin()
	for i in 2:
		if _choice_rect(i).has_point(p):
			_sel = i
			if e is InputEventMouseButton and e.pressed:
				answered.emit(i == 0)
	accept_event()

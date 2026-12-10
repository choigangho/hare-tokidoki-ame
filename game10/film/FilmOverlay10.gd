class_name FilmOverlay10
extends CanvasLayer
## 단편 영화 화면 글씨: 암전·자막(한국어)·휴대폰 알림·제목. 본 게임 Hud10 과 따로(감독을 멈춰 두므로).

const FONT_KO := "res://game10/ui/fonts/PretendardJP-Regular.otf"
const FONT_TITLE := "res://game10/ui/fonts/ShipporiMincho-Regular-JIS.ttf"

var black: ColorRect
var sub: Label
var title: Label
var phone: PanelContainer
var phone_who: Label
var phone_text: Label
var fade_a := 1.0
var fade_to := 1.0
var fade_spd := 1.0
var sub_left := 0.0
var phone_left := 0.0
var title_a := 0.0
var title_to := 0.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS      # 일시정지 중에도 P 를 받음
	black = ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sub = _label(FONT_KO, 30)
	sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_top = -150; sub.offset_bottom = -70
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("outline_size", 6)
	title = _label(FONT_TITLE, 54)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.modulate.a = 0.0
	# 휴대폰 알림(오른쪽 위 작은 판)
	phone = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.09, 0.82)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 14; sb.content_margin_bottom = 16
	phone.add_theme_stylebox_override("panel", sb)
	phone.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	phone.offset_left = -560; phone.offset_right = -40; phone.offset_top = 40
	phone.modulate.a = 0.0
	add_child(phone)
	var vb := VBoxContainer.new()
	phone.add_child(vb)
	phone_who = _label(FONT_KO, 20, vb)
	phone_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	phone_who.modulate = Color(1, 1, 1, 0.6)
	phone_text = _label(FONT_KO, 25, vb)
	phone_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	phone_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_text.custom_minimum_size.x = 470


func _label(font_path: String, px: int, parent: Node = null) -> Label:
	var l := Label.new()
	if ResourceLoader.exists(font_path):
		l.add_theme_font_override("font", load(font_path))
	l.add_theme_font_size_override("font_size", px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else self).add_child(l)
	return l


## 암전(a=1 검정) sec 초에 걸쳐
func fade(a: float, sec: float) -> void:
	fade_to = a
	fade_spd = 1.0 / maxf(0.01, sec)
	if sec <= 0.0: fade_a = a


func say(text: String, sec: float) -> void:
	sub.text = text
	sub_left = sec


func toast(who: String, text: String, sec: float) -> void:
	phone_who.text = who
	phone_text.text = text
	phone_left = sec


func show_title(text: String, on: bool) -> void:
	title.text = text
	title_to = 1.0 if on else 0.0


func _process(dt: float) -> void:
	fade_a = move_toward(fade_a, fade_to, fade_spd * dt)
	black.color.a = fade_a
	black.visible = fade_a > 0.001
	sub_left -= dt
	sub.modulate.a = clampf(sub_left / 0.3, 0.0, 1.0)
	phone_left -= dt
	phone.modulate.a = move_toward(phone.modulate.a, 1.0 if phone_left > 0.0 else 0.0, dt * 3.0)
	title_a = move_toward(title_a, title_to, dt * 0.6)
	title.modulate.a = title_a


# ------------------------------------------------------------------ 일시정지(P)
var pause_lbl: Label

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).physical_keycode == KEY_P:
		get_tree().paused = not get_tree().paused
		if pause_lbl == null:
			pause_lbl = _label(FONT_KO, 26)
			pause_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			pause_lbl.offset_top = 40; pause_lbl.offset_bottom = 90
			pause_lbl.offset_left = -300; pause_lbl.offset_right = 300
			pause_lbl.text = "일시정지 — P 로 이어서"
		pause_lbl.visible = get_tree().paused
		get_viewport().set_input_as_handled()

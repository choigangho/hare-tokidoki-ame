class_name Hud10 extends Control
## 기본 화면 글씨 — 언리얼 SAsaHud 를 간단히 옮김. 감독(Director10) 값을 읽어 그리기만 함.
## UI 스레드가 modules/story/ui/ 에 제대로 된 화면을 만들면 이 노드는 끄면 됨(그룹 hud_fallback).

var font: Font
var serif: Font
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("hud_fallback")
	add_to_group("hide_in_photo")
	font = _font("res://assets/fonts/PretendardJP-Regular.otf")
	serif = _font("res://assets/fonts/GowunBatang-Regular.ttf")
	if serif == ThemeDB.fallback_font:
		serif = font


func _font(p: String) -> Font:
	if ResourceLoader.exists(p):
		return load(p)
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Apple SD Gothic Neo", "Noto Sans CJK KR", "Malgun Gothic", "sans-serif"])
	return sf


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _text(s: String, at: Vector2, fs: int, col: Color, f: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER, width := -1.0) -> void:
	if s == "":
		return
	f = f if f else font
	var w: float = width if width > 0 else get_viewport_rect().size.x
	var x: float = at.x - w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x
	# 그림자 한 겹(밝은 바닥에서도 읽히게)
	draw_string(f, Vector2(x + 1.5, at.y + 1.5), s, align, w, fs, Color(0, 0, 0, col.a * 0.6))
	draw_string(f, Vector2(x, at.y), s, align, w, fs, col)


func _draw() -> void:
	var d := Director10.shared
	if d == null:
		return
	var sz := get_viewport_rect().size
	var u := sz.y / 900.0                       # 900 높이 기준 크기
	var cx := sz.x * 0.5

	# 뷰파인더(사진 단계, UI 카메라가 없을 때)
	if d.viewfinder and get_tree().get_first_node_in_group("film_camera") == null:
		var m := 70.0 * u
		var c := Color(1, 1, 1, 0.75) if d.aligned else Color(1, 1, 1, 0.35)
		var r := Rect2(m * 2.2, m, sz.x - m * 4.4, sz.y - m * 2)
		draw_rect(r, c, false, 2.0 * u)
		draw_line(Vector2(cx - 14 * u, sz.y * 0.5), Vector2(cx + 14 * u, sz.y * 0.5), c, 1.5 * u)
		draw_line(Vector2(cx, sz.y * 0.5 - 14 * u), Vector2(cx, sz.y * 0.5 + 14 * u), c, 1.5 * u)

	# 목표·안내
	if d.objective != "" and d.fade_a < 0.5:
		_text("· " + d.objective, Vector2(40 * u, 54 * u), int(20 * u), Color(1, 1, 1, 0.8), font, HORIZONTAL_ALIGNMENT_LEFT, sz.x * 0.6)
	if d.hint != "":
		_text(d.hint, Vector2(cx, sz.y - 150 * u), int(18 * u), Color(1, 0.95, 0.8, 0.9))
	if d.prompt != "":
		_text(d.prompt, Vector2(cx, sz.y * 0.5 + 90 * u), int(22 * u), Color(1, 1, 1, 0.95))

	# 길 화살표
	if d.arrow and d.fade_a < 0.5:
		var p := Vector2(cx, sz.y - 70 * u)
		var a := -d.arrow_angle
		var dir := Vector2(sin(a), -cos(a))
		var side := Vector2(-dir.y, dir.x)
		var pts := PackedVector2Array([p + dir * 18 * u, p - dir * 10 * u + side * 11 * u, p - dir * 4 * u, p - dir * 10 * u - side * 11 * u])
		draw_colored_polygon(pts, Color(1, 1, 1, 0.7))
		_text("%d m" % roundi(d.arrow_dist), p + Vector2(0, 34 * u), int(14 * u), Color(1, 1, 1, 0.6))

	# 휴대폰 문자(2036)
	if d.phone_a > 0.01 and d.phone_text != "":
		var w := 360.0 * u
		var r2 := Rect2(sz.x - w - 40 * u, sz.y - 260 * u + (1.0 - d.phone_a) * 60 * u, w, 150 * u)
		draw_rect(r2, Color(0.08, 0.09, 0.1, 0.88 * d.phone_a))
		_text(d.phone_who, r2.position + Vector2(18 * u, 34 * u), int(15 * u), Color(0.7, 0.8, 0.9, d.phone_a), font, HORIZONTAL_ALIGNMENT_LEFT, w - 36 * u)
		_text(d.phone_text, r2.position + Vector2(18 * u, 70 * u), int(17 * u), Color(1, 1, 1, d.phone_a), font, HORIZONTAL_ALIGNMENT_LEFT, w - 36 * u)

	# 노트
	if d.notebook_open:
		var r3 := Rect2(cx - 300 * u, 110 * u, 600 * u, sz.y - 220 * u)
		draw_rect(r3, Color(0.93, 0.9, 0.82, 0.96))
		var y := r3.position.y + 56 * u
		_text(U.T("HUD_NOTE", "노트"), Vector2(cx, y), int(24 * u), Color(0.2, 0.18, 0.15), serif)
		y += 44 * u
		for n in d.note_done:
			_text("✓  " + n, Vector2(r3.position.x + 40 * u, y), int(18 * u), Color(0.35, 0.33, 0.3), serif, HORIZONTAL_ALIGNMENT_LEFT, r3.size.x - 80 * u)
			y += 32 * u
		for n in d.note_todo:
			_text("○  " + n, Vector2(r3.position.x + 40 * u, y), int(18 * u), Color(0.15, 0.13, 0.1), serif, HORIZONTAL_ALIGNMENT_LEFT, r3.size.x - 80 * u)
			y += 32 * u
		_text(U.T("HUD_NOTE_CLOSE", "Tab  닫기"), Vector2(cx, r3.end.y - 24 * u), int(14 * u), Color(0.4, 0.38, 0.34), font)

	# 자막
	if d.sub_a > 0.01 and d.sub_text != "":
		var line := (d.sub_who + "  " if d.sub_who != "" else "") + d.sub_text
		_text(line, Vector2(cx, sz.y - 96 * u), int(24 * u), Color(1, 1, 1, d.sub_a), serif)

	# 현상(암실): 붉은 빛 + 사진이 천천히 떠오름
	if d.develop_t >= 0.0:
		var k := clampf(d.develop_t / maxf(d.develop_sec, 0.1), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.16, 0.02, 0.01, 1))
		var n := d.photos.size()
		if n > 0:
			var cols := mini(n, 4)
			var rows := ceili(n / 4.0)
			var pw := minf(sz.x * 0.8 / cols, 320 * u)
			var ph := pw * 9.0 / 16.0
			var x0 := cx - cols * (pw + 16 * u) * 0.5
			var y0 := sz.y * 0.5 - rows * (ph + 16 * u) * 0.5
			for i in n:
				var a2 := clampf(k * 1.6 - i * 0.12, 0.0, 1.0)
				var rr := Rect2(x0 + (i % 4) * (pw + 16 * u), y0 + (i / 4) * (ph + 16 * u), pw, ph)
				draw_texture_rect(d.photos[i], rr, false, Color(1, 0.55, 0.5, a2))
		else:
			_text(U.T("HUD_DEVELOPING", "현상 중"), Vector2(cx, sz.y * 0.5), int(22 * u), Color(1, 0.4, 0.35, 0.6 + 0.3 * sin(t * 2.0)), serif)

	# 암전
	if d.fade_a > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, d.fade_a))
	# 장 카드·자리 이름
	if d.card_a > 0.01 and d.card_lines.size():
		if d.card_dim > 0.0:
			draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, d.card_dim * d.card_a))
		var n2 := d.card_lines.size()
		var y2 := sz.y * 0.5 - (n2 - 1) * 22 * u
		for i in n2:
			var big := i == 0
			_text(d.card_lines[i], Vector2(cx, y2), int((34 if big else 19) * u), Color(1, 1, 1, d.card_a * (1.0 if big else 0.75)), serif)
			y2 += 44 * u
	# 셔터·번쩍
	if d.flash_a > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, d.flash_a))

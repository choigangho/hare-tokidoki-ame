extends CanvasLayer
## Screen UI: captions, dialogue, narration, prompt, choices, fades, chapter cards, objective, hints.

signal advanced

var _busy := 0
var _font: SystemFont
var root: Control
var fade_rect: ColorRect
var caption_lbl: Label
var objective_lbl: Label
var prompt_lbl: Label
var hint_lbl: Label
var dot: ColorRect
var box: PanelContainer
var speaker_lbl: Label
var text_lbl: RichTextLabel
var chapter_box: VBoxContainer
var choice_box: VBoxContainer

func _ready() -> void:
	layer = 10
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Malgun Gothic", "Noto Sans CJK KR", "Noto Sans KR", "Hiragino Sans", "Yu Gothic"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var theme := Theme.new()
	theme.default_font = _font
	theme.default_font_size = 22
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	add_child(root)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	caption_lbl = _label(20, Color(1, 1, 1, 0.92))
	caption_lbl.position = Vector2(48, 40)
	objective_lbl = _label(18, Color(1, 1, 1, 0.7))
	objective_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	objective_lbl.position = Vector2(-48, 40)
	objective_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	objective_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	prompt_lbl = _label(20, Color(1, 1, 1, 0.95))
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER)
	prompt_lbl.position.y = 46
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH

	hint_lbl = _label(17, Color(1, 1, 1, 0.65))
	hint_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_lbl.position.y = -40
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH

	dot = ColorRect.new()
	dot.color = Color(1, 1, 1, 0.75)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dot)

	box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.025, 0.035, 0.62)
	sb.set_content_margin_all(22)
	sb.corner_radius_top_left = 4; sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4; sb.corner_radius_bottom_right = 4
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.custom_minimum_size = Vector2(900, 0)
	box.position = Vector2(-450, -190)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	box.add_child(v)
	speaker_lbl = _label(18, Color(0.95, 0.82, 0.62), false)
	v.add_child(speaker_lbl)
	text_lbl = RichTextLabel.new()
	text_lbl.fit_content = true
	text_lbl.bbcode_enabled = true
	text_lbl.custom_minimum_size = Vector2(856, 0)
	text_lbl.add_theme_font_size_override("normal_font_size", 23)
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(text_lbl)
	box.visible = false
	root.add_child(box)

	choice_box = VBoxContainer.new()
	choice_box.set_anchors_preset(Control.PRESET_CENTER)
	choice_box.position = Vector2(-260, -40)
	choice_box.custom_minimum_size = Vector2(520, 0)
	choice_box.add_theme_constant_override("separation", 10)
	root.add_child(choice_box)

	chapter_box = VBoxContainer.new()
	chapter_box.set_anchors_preset(Control.PRESET_CENTER)
	chapter_box.alignment = BoxContainer.ALIGNMENT_CENTER
	chapter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chapter_box)
	root.add_child(fade_rect)

func _label(size: int, col: Color, add := true) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if add:
		root.add_child(l)
	return l

func is_busy() -> bool:
	return _busy > 0

func _input(e: InputEvent) -> void:
	if box.visible and (e.is_action_pressed("advance") or e.is_action_pressed("interact") or e.is_action_pressed("advance_click")):
		advanced.emit()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ text
func caption(text: String, secs := 4.0) -> void:
	caption_lbl.text = text
	caption_lbl.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(caption_lbl, "modulate:a", 0.0, 1.2)

func objective(text: String) -> void:
	objective_lbl.text = text

func prompt(text: String) -> void:
	prompt_lbl.text = text

func hint(text: String, secs := 6.0) -> void:
	hint_lbl.text = text
	hint_lbl.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(hint_lbl, "modulate:a", 0.0, 1.5)

## Dialogue line. auto > 0 advances by itself after that many seconds.
func say(speaker: String, text: String, auto := 0.0) -> void:
	_busy += 1
	box.visible = true
	speaker_lbl.text = speaker
	speaker_lbl.visible = speaker != ""
	text_lbl.text = text
	text_lbl.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(text_lbl, "visible_ratio", 1.0, max(0.25, text.length() * 0.028))
	if auto > 0.0:
		await get_tree().create_timer(auto + text.length() * 0.03).timeout
	else:
		await advanced
		if text_lbl.visible_ratio < 1.0:
			tw.kill(); text_lbl.visible_ratio = 1.0
			await advanced
	box.visible = false
	_busy -= 1

func narr(text: String, auto := 0.0) -> void:
	await say("", text, auto)

func choice(options: Array) -> String:
	_busy += 1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c in choice_box.get_children():
		c.queue_free()
	var picked := [""]
	for o in options:
		var b := Button.new()
		b.text = o.text
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func(): picked[0] = o.id; advanced.emit())
		choice_box.add_child(b)
	await advanced
	while picked[0] == "":
		await advanced
	for c in choice_box.get_children():
		c.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_busy -= 1
	return picked[0]

# ------------------------------------------------------------------ screen
func fade(to: float, dur := 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", to, dur)
	await tw.finished

func chapter(title: String, sub: String, date: String) -> void:
	for c in chapter_box.get_children():
		c.queue_free()
	var t := _label(44, Color(1, 1, 1), false)
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d := _label(20, Color(1, 1, 1, 0.75), false)
	d.text = date + ("   " + sub if sub != "" else "")
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_box.add_child(t)
	chapter_box.add_child(d)
	chapter_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(chapter_box, "modulate:a", 1.0, 1.2)
	tw.tween_interval(2.2)
	tw.tween_property(chapter_box, "modulate:a", 0.0, 1.2)
	await tw.finished

extends CanvasLayer
## Walk rewards (DESIGN_WALK §5): photo spots → album, district names and shortcuts → hand-drawn map,
## and the pencil trail of everywhere the player has walked.
##   [F] take the photo when a spot is framed   [Tab] album   [M] map
## Harness hooks: try_photo(), show_overlay("album"|"map"), hide_overlay().

signal photographed(id: String)

const TRAIL_STEP := 2.0
const TRAIL_BREAK := 12.0        # a jump longer than this (placement, warp) starts a new pencil stroke
const FACE_ANGLE := 0.38         # rad: how squarely the camera must face a photo subject
const MAP_RECT := Rect2(-235.0, -190.0, 480.0, 500.0)   # world x/z the paper covers
const THUMB := Vector2i(384, 216)

var found := {}                  # id -> {title, kind, line, hour, era, tex}
var trail: Array[PackedVector2Array] = []
var _target: Discovery = null
var _busy := false
var _overlay := ""
var _font: SystemFont
var _root: Control
var _prompt: Label
var _flash: ColorRect
var _panel: Control

func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Malgun Gothic", "Noto Sans CJK KR", "Noto Sans KR", "Hiragino Sans", "Yu Gothic"])
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = _font
	_root.theme = th
	add_child(_root)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 19)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 0.95))
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_prompt.add_theme_constant_override("shadow_offset_x", 1)
	_prompt.add_theme_constant_override("shadow_offset_y", 1)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position.y = 78
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_prompt)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

func _setup_input() -> void:
	for a: Array in [["photo", KEY_F], ["album", KEY_TAB], ["map", KEY_M]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		var ev := InputEventKey.new()
		ev.physical_keycode = a[1]
		InputMap.action_add_event(a[0], ev)

func total(kind := "photo") -> int:
	var n := 0
	for d: Discovery in get_tree().get_nodes_in_group("discovery"):
		if d.kind == kind: n += 1
	return n

# ------------------------------------------------------------------ per frame: trail, passive finds, framing
func _process(_dt: float) -> void:
	var pl: Node3D = Game.player
	if pl == null or not is_instance_valid(pl) or not pl.is_inside_tree():
		return
	var p := Vector2(pl.global_position.x, pl.global_position.z)
	if trail.is_empty() or trail[-1].is_empty():
		trail.append(PackedVector2Array([p]))
	else:
		var d := trail[-1][-1].distance_to(p)
		if d > TRAIL_BREAK:
			trail.append(PackedVector2Array([p]))
		elif d >= TRAIL_STEP:
			trail[-1].append(p)
	if _overlay != "" or _busy:
		_set_target(null)
		return
	var cam: Camera3D = pl.get("cam")
	var eye := cam.global_position
	var fw := -cam.global_transform.basis.z
	var best: Discovery = null
	var best_a := INF
	for d: Discovery in get_tree().get_nodes_in_group("discovery"):
		if found.has(d.id) or not d.open_now():
			continue
		var dp := d.global_position
		var hd := Vector2(dp.x - p.x, dp.z - p.y).length()
		if hd > d.radius or absf(dp.y - pl.global_position.y) > 3.0:
			continue
		if d.kind != "photo":
			_record(d, null)
			UI.hint(d.title if d.kind == "place" else "지름길을 알아냈다 — " + d.title, 4.0)
			continue
		var a := fw.angle_to(d.subject - eye)
		if a < FACE_ANGLE and a < best_a and _visible(pl, eye, d.subject):
			best = d; best_a = a
	_set_target(best)

func _set_target(d: Discovery) -> void:
	if d == _target: return
	_target = d
	_prompt.text = ("[F] 사진 찍기 — " + d.title) if d else ""

func _visible(pl: Node3D, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [pl.get_rid()]
	var hit := pl.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.position.distance_to(to) < 2.5

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("photo") and _target and _overlay == "" and not UI.is_busy():
		try_photo()
	elif e.is_action_pressed("album") or e.is_action_pressed("map"):
		var which := "album" if e.is_action_pressed("album") else "map"
		if _overlay == which: hide_overlay()
		else: show_overlay(which)
	elif e.is_action_pressed("menu") and _overlay != "":
		hide_overlay()
	else:
		return
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ photo
## Takes the framed photo if one is in view; returns its id ("" when nothing is framed).
func try_photo() -> String:
	if _target == null:
		_process(0.0)
	var d := _target
	if d == null or _busy:
		return ""
	_busy = true
	_set_target(null)
	UI.root.visible = false
	_root.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	UI.root.visible = true
	_root.visible = true
	img.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_LANCZOS)
	_record(d, ImageTexture.create_from_image(img))
	_flash.color.a = 0.85
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.45)
	UI.caption(d.title + ("\n" + d.line if d.line != "" else ""), 5.0)
	_busy = false
	photographed.emit(d.id)
	return d.id

func _record(d: Discovery, tex: Texture2D) -> void:
	found[d.id] = {"title": d.title, "kind": d.kind, "line": d.line, "pos": Vector2(d.global_position.x, d.global_position.z),
		"hour": Game.state.get("hour", 12.0), "era": Game.era(), "tex": tex}

# ------------------------------------------------------------------ overlays
func show_overlay(which: String) -> void:
	hide_overlay()
	_overlay = which
	UI._busy += 1
	_panel = _album_panel() if which == "album" else _map_panel()
	_root.add_child(_panel)
	_root.move_child(_flash, -1)

func hide_overlay() -> void:
	if _overlay == "":
		return
	_overlay = ""
	UI._busy -= 1
	if _panel:
		_panel.queue_free()
		_panel = null

func _paper() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.9, 0.82)
	sb.border_color = Color(0.72, 0.66, 0.55)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 18
	pc.add_theme_stylebox_override("panel", sb)
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pc.offset_left = 90; pc.offset_right = -90; pc.offset_top = 50; pc.offset_bottom = -50
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pc

func _ink(lbl: Label, size: int, col := Color(0.22, 0.2, 0.18)) -> Label:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _album_panel() -> Control:
	var pc := _paper()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pc.add_child(v)
	var shots: Array = []
	for id: String in found:
		if found[id].kind == "photo": shots.append(id)
	var head := _ink(Label.new(), 30)
	head.text = "앨범      %d / %d" % [shots.size(), total("photo")]
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	var slots := maxi(8, mini(12, shots.size() + 4 - shots.size() % 4))
	for i in slots:
		var cell := VBoxContainer.new()
		var frame := PanelContainer.new()
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(0.99, 0.98, 0.95)
		fs.set_content_margin_all(7)
		fs.shadow_color = Color(0, 0, 0, 0.18)
		fs.shadow_size = 4
		frame.add_theme_stylebox_override("panel", fs)
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(296, 166)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var cap := _ink(Label.new(), 16, Color(0.3, 0.27, 0.24))
		if i < shots.size():
			var e: Dictionary = found[shots[i]]
			tr.texture = e.tex
			cap.text = "%s   %02d:%02d" % [e.title, int(e.hour), int(fmod(e.hour, 1.0) * 60.0)]
		else:
			var blank := ColorRect.new()
			blank.color = Color(0.86, 0.83, 0.76)
			blank.custom_minimum_size = Vector2(296, 166)
			frame.add_child(blank)
			cap.text = " "
		if tr.texture: frame.add_child(tr)
		cell.add_child(frame)
		cell.add_child(cap)
		grid.add_child(cell)
	var foot := _ink(Label.new(), 16, Color(0.4, 0.37, 0.33))
	foot.text = "[Tab] 닫기    [M] 지도"
	v.add_child(foot)
	return pc

func _map_panel() -> Control:
	var pc := _paper()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	pc.add_child(h)
	var canvas := MapCanvas.new()
	canvas.album = self
	canvas.custom_minimum_size = Vector2(740, 770)
	h.add_child(canvas)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	h.add_child(side)
	var head := _ink(Label.new(), 30)
	head.text = "朝霧町 산책 지도"
	side.add_child(head)
	var n_ph := 0; var n_pl := 0; var n_pa := 0
	for id: String in found:
		match found[id].kind:
			"photo": n_ph += 1
			"place": n_pl += 1
			"path": n_pa += 1
	var walked := 0.0
	for seg in trail:
		for i in range(1, seg.size()): walked += seg[i].distance_to(seg[i - 1])
	var st := _ink(Label.new(), 18, Color(0.3, 0.28, 0.25))
	st.text = "걸은 거리  %.1f km\n사진  %d / %d\n지명  %d / %d\n지름길  %d / %d" % [walked / 1000.0, n_ph, total("photo"), n_pl, total("place"), n_pa, total("path")]
	side.add_child(st)
	var foot := _ink(Label.new(), 16, Color(0.4, 0.37, 0.33))
	foot.text = "\n[M] 닫기    [Tab] 앨범"
	side.add_child(foot)
	return pc

## The paper map: river wash, pencil trail, names and marks of what has been found, the player.
class MapCanvas extends Control:
	var album: Node

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _to(p: Vector2) -> Vector2:
		var r: Rect2 = MAP_RECT
		var s := minf(size.x / r.size.x, size.y / r.size.y)
		return (p - r.position) * s

	func _draw() -> void:
		var font: Font = album._font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.94, 0.88))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.55, 0.47), false, 1.5)
		# river: a printed watercolour wash so the sheet is never fully blank
		var rl := Terrain.river_line()
		var rp := PackedVector2Array()
		for q in rl:
			if MAP_RECT.grow(40.0).has_point(q): rp.append(_to(q))
		if rp.size() > 1:
			var s := size.y / MAP_RECT.size.y
			draw_polyline(rp, Color(0.55, 0.7, 0.8, 0.45), Terrain.RIVER_W * s, true)
		# pencil trail, drawn twice slightly offset for a hand-drawn line
		var ink := Color(0.27, 0.25, 0.23, 0.85)
		for seg: PackedVector2Array in album.trail:
			if seg.size() < 2: continue
			var a := PackedVector2Array()
			for q in seg: a.append(_to(q))
			draw_polyline(a, ink, 2.2, true)
			for i in a.size(): a[i] += Vector2(0.9, -0.7)
			draw_polyline(a, Color(ink, 0.25), 1.2, true)
		# finds
		for id: String in album.found:
			var e: Dictionary = album.found[id]
			var c := _to(e.pos)
			match e.kind:
				"place":
					draw_string(font, c + Vector2(-60, 0), e.title, HORIZONTAL_ALIGNMENT_CENTER, 120, 19, Color(0.2, 0.18, 0.16, 0.9))
				"path":
					draw_circle(c, 3.5, Color(0.55, 0.3, 0.2, 0.9))
					draw_string(font, c + Vector2(6, -4), e.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.45, 0.28, 0.2))
				_:
					draw_rect(Rect2(c - Vector2(4, 3), Vector2(8, 6)), Color(0.75, 0.3, 0.22), false, 1.6)
					draw_string(font, c + Vector2(7, 4), e.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.4, 0.3, 0.25, 0.85))
		# player arrow
		var pl: Node3D = Game.player
		if pl:
			var c := _to(Vector2(pl.global_position.x, pl.global_position.z))
			var yaw: float = pl.get("yaw")
			var f := Vector2(-sin(yaw), -cos(yaw))
			var r := Vector2(-f.y, f.x)
			draw_colored_polygon(PackedVector2Array([c + f * 9.0, c - f * 5.0 + r * 5.0, c - f * 5.0 - r * 5.0]), Color(0.8, 0.25, 0.2))
		# compass
		var n := Vector2(size.x - 34, 44)
		draw_line(n + Vector2(0, 16), n - Vector2(0, 16), Color(0.3, 0.28, 0.25), 1.5)
		draw_string(font, n + Vector2(-6, -20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.3, 0.28, 0.25))

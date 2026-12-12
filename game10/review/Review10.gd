class_name Review10 extends CanvasLayer
## 지적 게임 — 마을을 걸으며 이상한 곳에 핀을 꽂는 검수 놀이. 시작: res://game10/review/Review.tscn (tools/review/play.sh)
##   G = 시야 지적(지금 화면 전체: 화면·눈 자리·보이는 것 목록이 같이 적힘).
##   1~6 = 보는 곳에 그 종류로 핀(왼쪽 클릭 = 이상함) → 글(안 써도 됨) → Enter. 화면·좌표·집 id·높이는 알아서 적힘.
##   M 큰 지도(눌러서 순간이동) · L 보낸 지적 처리 상태 목록(눌러서 그 자리로) · Z 방금 것 취소 · P 조각 합격 도장 · B(또는 F9) 보내기 · H 도움말
## 뼈대(Main10·Director10·Town10·Player10)는 안 고침: 그룹·static shared 만 읽음. 파일 모양은 ReviewStore10 머리말.

const LAYER_KO := {"SM_Terrain": "땅", "SM_Paths": "길", "SM_Walls": "옹벽·담", "SM_Houses": "집", "SM_Buildings": "시설", "SM_Story": "이야기 건물"}
const REACH := 200.0

var world := ReviewWorld10.new()
var store := ReviewStore10.new()
var sfx: ReviewSfx10
var map: ReviewMap10
var hud: Control
var panel: PanelContainer
var p_title: Label
var p_thumb: TextureRect
var p_edit: LineEdit
var p_btns: Array[Button] = []
var font: Font
var u := 1.0

var mode := "wait"               # wait(마을 짓는 중) · walk · edit(글 쓰는 중) · map(큰 지도) · list(처리 상태 목록)
var aim_tick := 0
var aim := {}                    # 지금 보는 곳(광선이 닿은 데)
var pending := {}
var pending_img: Image
var pending_kind := 0
var markers := {}                # 핀 id → Node3D
var marker_root: Node3D
var focus: Dictionary = {}       # 조준선 가까이 있는 기존 핀
var toasts: Array[Dictionary] = []
var help_on := true
var combo := 0
var last_pin_t := -999.0
var clock := 0.0
var session_pts := 0
var session_n := 0
var made: Array[Dictionary] = [] # 이번 판에 꽂은 것(Z 로 되돌림)
var menu_events: Array[InputEvent] = []
var send_thread: Thread
var send_out: Array = []
var send_code := 0
var cover := 0.0
var chunk_seen := {}             # 조각 id → 걸은 칸 수
var cur_chunk := ""
var fence: StaticBody3D          # 조각 해금: 열린 조각 둘레의 안 보이는 벽
var fresh := {}                  # 이번에 켜서 처음 본 답(id → true) — 목록에 "새 답"
var list_rows: Array = []        # 목록 한 줄 = [Rect2, 핀]
var list_scroll := 0
var auto_test := ""              # 시험: --review-test=폴더 (스스로 핀 꽂고 화면 저장 뒤 끝)


func _ready() -> void:
	layer = 20
	font = load("res://game10/ui/fonts/PretendardJP-Regular.otf") if ResourceLoader.exists("res://game10/ui/fonts/PretendardJP-Regular.otf") else ThemeDB.fallback_font
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--review-test="): auto_test = a.substr(14)
	store.open_dir()
	var wp := U.DATA + ("v11/world_v11.json" if Town10.world == "v11" else "world_v10.json")
	if not world.load_world(wp):
		push_warning("[review] 지도 자료 없음: %s (지도는 비어 보임)" % wp)
	sfx = ReviewSfx10.new()
	add_child(sfx)
	marker_root = Node3D.new()
	marker_root.name = "ReviewPins"
	get_parent().add_child.call_deferred(marker_root)
	_build_ui()
	_build_fence()
	for c in store.state.get("cells", []):
		if c is Array and (c as Array).size() == 2:
			_visit(Vector2i(int(c[0]), int(c[1])), false)
	get_viewport().size_changed.connect(_layout)
	_layout()
	for p in store.pins: _marker(p)
	print("[review] 지적 %d개 읽음, 폴더 %s, 판 %s" % [store.pins.size(), store.dir, store.build])


func _exit_tree() -> void:
	_save_cells()
	if send_thread and send_thread.is_started(): send_thread.wait_to_finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _save_cells()


func _save_cells() -> void:
	var cells: Array = []
	for c: Vector2i in map.visited: cells.append([c.x, c.y])
	store.state["cells"] = cells
	store.save_state()


## 조각 해금(world json chunks 에 open 이 있을 때): 열린 조각 둘레에 안 보이는 벽 — 충돌만, 높이 넉넉히.
func _build_fence() -> void:
	var edges := world.fence_edges()
	if edges.is_empty(): return
	fence = StaticBody3D.new()
	fence.name = "ReviewFence"
	for e: Array in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var n: Vector2 = e[2]
		var m := (a + b) * 0.5 + n * 0.2
		var bx := BoxShape3D.new()
		bx.size = Vector3(a.distance_to(b) + 0.6, 400.0, 0.4)
		var cs := CollisionShape3D.new()
		cs.shape = bx
		cs.position = Vector3(m.x, 100.0, m.y)
		cs.rotation.y = atan2(-(b.y - a.y), b.x - a.x)
		fence.add_child(cs)
	get_parent().add_child.call_deferred(fence)
	print("[review] 조각 해금: 열린 조각 둘레 벽 %d 토막" % edges.size())


func _skip() -> Array[RID]:           # 광선이 무시할 것(나, 안 보이는 벽)
	var r: Array[RID] = [Player10.shared.get_rid()]
	if fence: r.append(fence.get_rid())
	return r


# ------------------------------------------------------------------ 화면 짜기
func _build_ui() -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	add_child(hud)
	map = ReviewMap10.new()
	map.world = world
	map.store = store
	map.font = font
	add_child(map)
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 0.94)
	sb.border_color = Color(1, 1, 1, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.visible = false
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	p_title = Label.new()
	vb.add_child(p_title)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	p_thumb = TextureRect.new()
	p_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hb.add_child(p_thumb)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	hb.add_child(right)
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 6)
	right.add_child(kinds)
	for i in ReviewStore10.KINDS.size():
		var b := Button.new()
		b.text = "%d %s" % [i + 1, ReviewStore10.KINDS[i]["name"]]
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.pressed.connect(_pick_kind.bind(i))
		kinds.add_child(b)
		p_btns.append(b)
	p_edit = LineEdit.new()
	p_edit.placeholder_text = "뭐가 이상한지 한 줄 (안 써도 됨)"
	p_edit.max_length = 300
	p_edit.text_submitted.connect(func(_t: String) -> void: _commit())
	right.add_child(p_edit)
	var hint := Label.new()
	hint.text = "Enter 저장   ·   Esc 취소   ·   Tab 종류 바꾸기"
	hint.modulate = Color(1, 1, 1, 0.6)
	right.add_child(hint)


func _layout() -> void:
	var sz := get_viewport().get_visible_rect().size
	u = sz.y / 900.0
	map.u = u
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = int(19 * u)
	panel.theme = th
	p_thumb.custom_minimum_size = Vector2(288, 162) * u
	var pw := 860.0 * u
	panel.position = Vector2((sz.x - pw) * 0.5, sz.y - 300.0 * u)
	panel.size = Vector2(pw, 0)
	_place_map()


func _place_map() -> void:
	var sz := get_viewport().get_visible_rect().size
	if map.big:
		map.size = Vector2(sz.x * 0.8, sz.y * 0.84)
		map.position = (sz - map.size) * 0.5
	else:
		var s := 250.0 * u
		map.size = Vector2(s, s)
		map.position = Vector2(sz.x - s - 16 * u, 16 * u)


# ------------------------------------------------------------------ 매 프레임
func _physics_process(_dt: float) -> void:
	_aim(false)


func _aim(force: bool) -> void:
	var pl := Player10.shared
	if pl == null or mode == "wait" or mode == "edit": return
	var from := pl.eye_pos()
	var q := PhysicsRayQueryParameters3D.create(from, from + pl.eye_dir() * REACH)
	q.exclude = _skip()
	var h := pl.get_world_3d().direct_space_state.intersect_ray(q)
	aim_tick += 1
	if h.is_empty(): aim = {}
	elif aim.is_empty() or aim_tick % 6 == 0 or force: aim = _describe(h, from)      # 이름 찾기는 1초에 10번만(집 300·길 150 을 훑음)
	else:
		aim["pos"] = h["position"]; aim["nrm"] = h["normal"]; aim["dist"] = from.distance_to(h["position"])


func _process(dt: float) -> void:
	clock += dt
	var pl := Player10.shared
	if pl == null: return
	if mode == "wait":
		if pl.frozen or Town10.shared == null or Town10.shared.progress < 1.0: return
		mode = "walk"
		_toast("지적 게임 시작!  이상한 데를 보고 1~6, 보이는 화면 전체는 G", Color(1, 1, 0.7), 4.0)
		_announce_replies()
		if auto_test != "": _run_test()
	var p2 := Vector2(pl.global_position.x, pl.global_position.z)
	if mode == "walk" and pl.is_on_floor(): _visit(ReviewWorld10.cell(p2), true)
	var ch := world.chunk_at(p2)
	if ch != cur_chunk:
		cur_chunk = ch
		if ch != "" and mode == "walk": sfx.play("tick")
	map.me = p2
	map.yaw = pl.yaw
	map.cur_chunk = cur_chunk
	_find_focus(pl)
	map.focus_id = String(focus.get("id", ""))
	map.tick(dt)
	for t in toasts: t["t"] = float(t["t"]) + dt
	toasts = toasts.filter(func(t: Dictionary) -> bool: return float(t["t"]) < float(t["life"]))
	if send_thread and send_thread.is_started() and not send_thread.is_alive():
		send_thread.wait_to_finish()
		send_thread = null
		_send_done()
	hud.queue_redraw()


func _visit(c: Vector2i, live: bool) -> void:
	if map.visited.has(c) or not world.target.has(c): return
	map.visited[c] = true
	var ch: String = world.target[c]
	chunk_seen[ch] = int(chunk_seen.get(ch, 0)) + 1
	var before := cover
	cover = float(map.visited.size()) / maxf(1.0, float(world.target.size()))
	if not live: return
	var miles: Array = store.state.get("miles", [])
	for m: int in [25, 50, 75, 100]:
		if before * 100.0 < m and cover * 100.0 >= m and not (float(m) in miles or m in miles):
			miles.append(m)
			store.state["miles"] = miles
			_score(30, "마을의 %d%% 를 걸었다!" % m, Color(0.5, 1, 0.8))
			sfx.play("rank")
	var total := int(world.chunk_cells.get(ch, 0))
	if total >= 6 and int(chunk_seen[ch]) == ceili(total * 0.9):
		_toast("조각 %s 를 거의 다 걸었어요 — 괜찮으면 P 로 합격 도장" % ch, Color(0.6, 1, 0.7), 5.0)
		sfx.play("save", 1.2)


## 광선이 닿은 곳을 사람이 읽을 말 + 스레드가 찾을 id 로
func _describe(h: Dictionary, from: Vector3) -> Dictionary:
	var pos: Vector3 = h["position"]
	var nrm: Vector3 = h["normal"]
	var col: Object = h["collider"]
	var lay := ""
	var slot := ""
	if col is Node:
		lay = String((col as Node).name).trim_suffix("_Body")
		if col is CollisionObject3D:
			var co := col as CollisionObject3D
			var own := co.shape_owner_get_owner(co.shape_find_owner(int(h["shape"])))
			if own is Node: slot = String((own as Node).name)
	var p2 := Vector2(pos.x, pos.z)
	var is_bld := lay in ["SM_Houses", "SM_Story", "SM_Buildings"]
	var inner := pos - nrm * 0.35
	var hs := world.house_at(Vector2(inner.x, inner.z))
	if hs.is_empty() and is_bld: hs = world.house_near(p2, 2.5)
	if not is_bld and not hs.is_empty() and lay in ["SM_Terrain", "SM_Paths"]: hs = {}       # 집터 안 마당 땅은 집이라 안 부름
	var ln := world.lane_near(p2, 4.0)
	var part := ""
	if is_bld: part = "지붕·윗면" if nrm.y > 0.45 else ("밑면" if nrm.y < -0.45 else "벽")
	elif lay == "SM_Walls": part = "윗면" if nrm.y > 0.6 else "옆면"
	var pl := Player10.shared
	var g := U.ground(pl.get_world_3d(), pos + nrm * 0.08, 0.0, 40.0, _skip())
	var above := 0.0 if (lay in ["SM_Terrain", "SM_Paths"] and nrm.y > 0.5) else maxf(0.0, pos.y - g.y)
	var s := String(LAYER_KO.get(lay, lay))
	if not hs.is_empty():
		s = "%s %s" % ["집" if not is_bld else s, hs["id"]]
		if hs["name"] != "": s += " (%s)" % hs["name"]
	elif lay == "SM_Paths" and not ln.is_empty():
		s = "길 %s" % ln["id"]
	if part != "": s += " · " + part
	return {"pos": pos, "nrm": nrm, "layer": lay, "slot": slot, "house": hs, "lane": ln, "part": part,
		"above": above, "dist": from.distance_to(pos), "say": s}


func _find_focus(pl: Player10) -> void:
	focus = {}
	if mode != "walk": return
	var from := pl.eye_pos()
	var dir := pl.eye_dir()
	var best := 0.07                                  # 약 4도
	for p in store.pins:
		var n: Node3D = markers.get(p["id"])
		if n == null or not n.visible: continue
		var to := n.global_position + (n.global_transform.basis.y * 0.55) - from
		var d := to.length()
		if d > 30.0 or d < 0.05: continue
		var ang := dir.angle_to(to / d)
		if d < 1.2: ang *= 0.3
		if ang < best:
			best = ang; focus = p


# ------------------------------------------------------------------ 입력
func _input(e: InputEvent) -> void:
	if mode == "wait": return
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		if mode == "edit":
			if k == KEY_ESCAPE:
				_cancel(); get_viewport().set_input_as_handled()
			elif k == KEY_TAB:
				_pick_kind((pending_kind + (ReviewStore10.KINDS.size() - 1 if (e as InputEventKey).shift_pressed else 1)) % ReviewStore10.KINDS.size())
				get_viewport().set_input_as_handled()
			return
		if mode == "map":
			if k == KEY_M or k == KEY_ESCAPE:
				_map_big(false); get_viewport().set_input_as_handled()
			return
		if mode == "list":
			if k == KEY_L or k == KEY_ESCAPE:
				_list(false); get_viewport().set_input_as_handled()
			return
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return        # 멈춤 화면 등
		if k >= KEY_1 and k <= KEY_6: _start_pin(k - KEY_1)
		elif k == KEY_G: _start_pin(0, true)                           # 시야 지적: 지금 보이는 화면 전체에 대해(2026-12-13)
		elif k == KEY_M: _map_big(true)
		elif k == KEY_L: _list(true)
		elif k == KEY_Z: _undo()
		elif k == KEY_P: _stamp()
		elif k == KEY_F9 or k == KEY_B: _send()                       # 맥북은 F9 가 안 먹어 B(보내기)도
		elif k == KEY_H: help_on = not help_on
		elif k == KEY_X and not focus.is_empty(): _remove(focus)
		elif k == KEY_Y and not focus.is_empty() and store.status_of(focus) == "fixed": _verify(focus, true)
		elif k == KEY_N and not focus.is_empty() and store.status_of(focus) == "fixed": _verify(focus, false)
		else: return
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and mode == "list" and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		list_scroll = maxi(0, list_scroll + (1 if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if mode == "walk" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_start_pin(0)
			get_viewport().set_input_as_handled()
		elif mode == "list":
			var mp := hud.get_local_mouse_position()
			for r: Array in list_rows:
				if (r[0] as Rect2).has_point(mp):
					_goto_pin(r[1]); break
			get_viewport().set_input_as_handled()
		elif mode == "map":
			var m := map.get_local_mouse_position()
			if Rect2(Vector2.ZERO, map.size).has_point(m): _warp(map.to_world(m))
			get_viewport().set_input_as_handled()


## Esc 가 멈춤 화면을 같이 열지 않게, 글 쓰는 동안·큰 지도 동안만 "menu" 단추를 비워 둠
func _hold_menu(on: bool) -> void:
	if not InputMap.has_action("menu"): return
	if on:
		if menu_events.is_empty():
			menu_events = InputMap.action_get_events("menu")
			InputMap.action_erase_events("menu")
	else:
		await get_tree().create_timer(0.25).timeout
		if mode == "walk" and not menu_events.is_empty():
			for ev in menu_events: InputMap.action_add_event("menu", ev)
			menu_events = []


# ------------------------------------------------------------------ 핀 꽂기
func _start_pin(kind: int, general := false) -> void:
	var pl := Player10.shared
	_aim(true)
	var seen: Array = []
	if general:                                                         # 시야 지적: 지금 보이는 화면 전체 → 화면 13×7 광선으로 보이는 것 목록 + 화면 한 장(고리 없이)
		seen = _view_list(pl)
		aim = {"pos": pl.global_position, "nrm": Vector3.UP, "house": {}, "lane": {}, "above": 0.0, "dist": 0.0,
			"say": "시야 지적(보이는 것 %d 가지)" % seen.size(), "layer": "view", "slot": "", "part": ""}
	if aim.is_empty():
		_toast("거긴 너무 멀거나 허공이에요 (%d m 안을 봐 주세요)" % int(REACH), Color(1, 0.6, 0.5))
		sfx.play("err")
		return
	mode = "edit"
	_hold_menu(true)
	pl.frozen = true
	pending_kind = kind
	var a := aim.duplicate()
	var pos: Vector3 = a["pos"]
	var nrm: Vector3 = a["nrm"]
	var hs: Dictionary = a["house"]
	var ln: Dictionary = a["lane"]
	var eye := pl.eye_pos()
	var feet := pl.global_position
	pending = {
		"id": store.new_id(), "world": Town10.world,
		"kind": ReviewStore10.KINDS[kind]["k"], "kind_name": ReviewStore10.KINDS[kind]["name"], "text": "",
		"at": _d3(pos), "normal": [snappedf(nrm.x, 0.01), snappedf(-nrm.z, 0.01), snappedf(nrm.y, 0.01)],
		"above_ground": snappedf(float(a["above"]), 0.01), "dist": snappedf(float(a["dist"]), 0.1),
		"chunk": world.chunk_at(Vector2(pos.x, pos.z)), "say": a["say"],
		"target": {"layer": a["layer"], "slot": a["slot"], "part": a["part"], "house": String(hs.get("id", "")), "name": String(hs.get("name", "")),
			"lane": String(ln.get("id", "")), "lane_d": snappedf(float(ln.get("d", 0.0)), 0.1)},
		"eye": {"at": _d3(eye), "yaw": snappedf(rad_to_deg(pl.yaw), 0.1), "pitch": snappedf(rad_to_deg(pl.pitch), 0.1),
			"tour": "%d,%d,%d,%.1f,%.1f" % [roundi(feet.x * 100), roundi(feet.z * 100), roundi(feet.y * 100), -rad_to_deg(pl.yaw) - 90.0, rad_to_deg(pl.pitch)]},
	}
	if general:
		var cam := get_viewport().get_camera_3d()
		pending["view"] = {"fov": snappedf(cam.fov if cam else 70.0, 0.1), "seen": seen}
	sfx.play("pin")
	# 화면 한 장(지적 게임 글씨·핀 숨기고), 찍은 자리 = 가운데 → 빨간 고리
	visible = false
	marker_root.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	visible = true
	marker_root.visible = true
	if img and not img.is_empty():
		if img.get_width() > 1920: img.resize(1920, int(1920.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGB8)
		if not general: _ring(img, ReviewStore10.KINDS[kind]["col"])
		pending_img = img
		p_thumb.texture = ImageTexture.create_from_image(img)
	if mode != "edit": return
	p_title.text = "지적 #%d   %s   ·   조각 %s   ·   땅에서 %.1f m" % [store.pins.size() + 1, pending["say"], pending["chunk"], float(pending["above_ground"])]
	_pick_kind(kind)
	p_edit.text = ""
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	p_edit.grab_focus.call_deferred()


static func _d3(p: Vector3) -> Array:        # Godot → 설계 m (x 동, y 북, z 위)
	return [snappedf(p.x, 0.01), snappedf(-p.z, 0.01), snappedf(p.y, 0.01)]


func _ring(img: Image, col: Color) -> void:
	var c := Vector2(img.get_width(), img.get_height()) * 0.5
	var r := img.get_height() * 0.035
	var w := maxf(2.0, img.get_height() * 0.004)
	for y in range(int(c.y - r - w - 2), int(c.y + r + w + 3)):
		for x in range(int(c.x - r - w - 2), int(c.x + r + w + 3)):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height(): continue
			var d := absf(Vector2(x, y).distance_to(c) - r)
			if d <= w: img.set_pixel(x, y, col)
			elif d <= w + 1.5: img.set_pixel(x, y, Color(0, 0, 0))


func _pick_kind(i: int) -> void:
	pending_kind = i
	for j in p_btns.size():
		p_btns[j].set_pressed_no_signal(j == i)
		p_btns[j].modulate = ReviewStore10.KINDS[j]["col"] if j == i else Color(1, 1, 1, 0.55)
	if not pending.is_empty():
		pending["kind"] = ReviewStore10.KINDS[i]["k"]
		pending["kind_name"] = ReviewStore10.KINDS[i]["name"]
	if panel.visible: sfx.play("tick")


func _close_panel() -> void:
	panel.visible = false
	p_edit.release_focus()
	_release_moves()
	mode = "walk"
	_hold_menu(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var pl := Player10.shared
	if pl: pl.frozen = false


func _cancel() -> void:
	pending = {}
	pending_img = null
	_close_panel()
	sfx.play("cancel")


func _commit() -> void:
	if mode != "edit" or pending.is_empty(): return
	var p := pending
	p["text"] = p_edit.text.strip_edges()
	pending = {}
	var first := true
	for o in store.pins:
		if String(o.get("chunk", "")) == String(p["chunk"]): first = false
	store.add_pin(p, pending_img)
	pending_img = null
	made.append(p)
	_marker(p)
	_close_panel()
	# 점수
	combo = combo + 1 if clock - last_pin_t < 45.0 else 1
	last_pin_t = clock
	session_n += 1
	var k: Dictionary = ReviewStore10.KINDS[ReviewStore10.kind_i(String(p["kind"]))]
	var pts := int(k["pt"])
	var why := String(k["name"])
	if p["text"] != "":
		pts += 5; why += " + 글"
	if first and String(p["chunk"]) != "":
		pts += 20; why += " + 조각 %s 첫 지적" % p["chunk"]
	if combo >= 2:
		pts += mini(10, (combo - 1) * 2); why += " + 연속 %d" % combo
	store.state["best_combo"] = maxi(int(store.state.get("best_combo", 0)), combo)
	_score(pts, why, k["col"])
	sfx.play("combo" if combo >= 3 else "save", 1.0 + 0.05 * mini(combo, 8))


func _score(pts: int, why: String, col: Color) -> void:
	var before := ReviewStore10.rank_of(int(store.state["score"]))
	store.state["score"] = int(store.state["score"]) + pts
	session_pts += pts
	_toast("+%d   %s" % [pts, why], col)
	var after := ReviewStore10.rank_of(int(store.state["score"]))
	if after != before:
		_toast("승급!  이제 당신은 「%s」" % after, Color(1, 0.9, 0.4), 5.0)
		sfx.play("rank")
	store.save_state()


func _undo() -> void:
	if made.is_empty():
		_toast("되돌릴 게 없어요", Color(1, 1, 1, 0.7)); return
	var p: Dictionary = made.pop_back()
	_drop(p)
	_toast("방금 지적 취소", Color(1, 1, 1, 0.8))


func _remove(p: Dictionary) -> void:
	made.erase(p)
	_drop(p)
	_toast("지적 지움", Color(1, 1, 1, 0.8))


func _drop(p: Dictionary) -> void:
	store.remove_pin(p)
	var n: Node3D = markers.get(p["id"])
	if n: n.queue_free()
	markers.erase(p["id"])
	focus = {}
	sfx.play("cancel")


func _verify(p: Dictionary, good: bool) -> void:
	if good:
		p["status"] = "closed"
		store.log_pin(p, "사용자 확인: 고쳐짐")
		_score(15, "고친 것 확인", Color(0.4, 1, 0.6))
		sfx.play("stamp")
	else:
		var rj: Array = p.get("rejected", [])
		rj.append(String((store.fixed[p["id"]] as Dictionary)["_hash"]))
		p["rejected"] = rj
		store.log_pin(p, "사용자 확인: 아직 이상함(다시 열림)")
		_toast("다시 열었어요 — 아직 이상함", Color(1, 0.6, 0.4))
		sfx.play("err")
	_marker(p)


func _stamp() -> void:
	if cur_chunk == "":
		_toast("여긴 조각 밖이에요", Color(1, 1, 1, 0.7)); return
	if store.stamps.has(cur_chunk):
		store.set_stamp(cur_chunk, false)
		_toast("조각 %s 합격 취소" % cur_chunk, Color(1, 1, 1, 0.8))
		sfx.play("cancel")
		return
	var open := 0
	for p in store.pins:
		if String(p.get("chunk", "")) == cur_chunk and store.status_of(p) in ["new", "doing", "fixed"] and String(p.get("kind", "")) != "good": open += 1
	store.set_stamp(cur_chunk, true)
	sfx.play("stamp")
	_score(30, "조각 %s 합격 도장 쾅!" % cur_chunk, Color(0.4, 1, 0.55))
	if open > 0: _toast("(이 조각에 열린 지적이 %d개 남아 있긴 해요)" % open, Color(1, 0.85, 0.5), 4.0)


# ------------------------------------------------------------------ 큰 지도·순간이동
func _map_big(on: bool) -> void:
	map.big = on
	mode = "map" if on else "walk"
	_hold_menu(on)
	marker_root.visible = not on          # 지도 뒤로 3D 이름표가 비치지 않게
	_place_map()
	var pl := Player10.shared
	if pl: pl.frozen = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	sfx.play("tick")


func _warp(p2: Vector2) -> void:
	var pl := Player10.shared
	if not world.allowed(p2):
		_toast("거긴 아직 잠긴 조각이에요", Color(1, 0.6, 0.5)); sfx.play("err"); return
	var q := PhysicsRayQueryParameters3D.create(Vector3(p2.x, 400.0, p2.y), Vector3(p2.x, -50.0, p2.y))
	q.exclude = _skip()
	var h := pl.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		_toast("거긴 땅이 없어요", Color(1, 0.6, 0.5)); sfx.play("err"); return
	var at: Vector3 = h["position"]
	pl.place(at + Vector3(0, 0.3, 0))
	_map_big(false)
	sfx.play("warp")
	_toast("순간이동!", Color(0.7, 0.9, 1))


# ------------------------------------------------------------------ 처리 상태(스레드 답) 알림·목록
const GROUPS := [
	["fixed", "고쳤대요 — 가서 Y/N", Color(0.4, 1, 0.55), "고쳤대요"],
	["doing", "하는 중", Color(1, 0.88, 0.45), "하는 중"],
	["wait", "보냄 · 답 기다림", Color(0.75, 0.85, 1), "답 기다림"],
	["unsent", "안 보냄 (B)", Color(1, 0.7, 0.4), "안 보냄"],
	["closed", "끝남", Color(1, 1, 1, 0.45), "끝남"],
]


## 켤 때: 지난번 뒤로 새로 온 답을 알림(새 판을 받아 tools/review/fixed 가 늘었을 때)
func _announce_replies() -> void:
	var nr := store.new_replies()
	if nr.is_empty(): return
	var nf := 0
	for p in nr:
		fresh[p["id"]] = true
		if store.status_of(p) == "fixed": nf += 1
	var s := "새 답 %d개" % nr.size()
	if nf > 0: s += " — 고쳤대요 %d" % nf
	if nr.size() - nf > 0: s += " · 하는 중 %d" % (nr.size() - nf)
	_toast(s + "   (L 목록)", Color(0.5, 1, 0.65), 6.0)
	sfx.play("stamp")
	store.mark_replies_seen()


func _group_count() -> Dictionary:
	var n := {}
	for p in store.pins:
		var g := store.group_of(p)
		n[g] = int(n.get(g, 0)) + 1
	return n


func _list(on: bool) -> void:
	mode = "list" if on else "walk"
	list_scroll = 0
	_hold_menu(on)
	marker_root.visible = not on
	map.visible = not on
	var pl := Player10.shared
	if pl: pl.frozen = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	sfx.play("tick")


## 목록에서 고른 핀: 그때 서 있던 자리·보던 쪽으로(그래야 바로 Y/N)
func _goto_pin(p: Dictionary) -> void:
	var pl := Player10.shared
	var e: Dictionary = p.get("eye", {})
	var tp := String(e.get("tour", "")).split(",")
	_list(false)                                       # 못 가도 알림이 보이게 먼저 닫음
	if tp.size() < 3:
		_toast("이 지적엔 자리 기록이 없어요", Color(1, 0.6, 0.5)); sfx.play("err"); return
	var feet := U.p([float(tp[0]), float(tp[1]), float(tp[2])])        # tour = 언리얼 cm
	if not world.allowed(Vector2(feet.x, feet.z)):
		_toast("거긴 아직 잠긴 조각이에요", Color(1, 0.6, 0.5)); sfx.play("err"); return
	pl.place(feet + Vector3(0, 0.15, 0))
	pl.yaw = deg_to_rad(float(e.get("yaw", 0.0)))
	pl.pitch = deg_to_rad(float(e.get("pitch", 0.0)))
	sfx.play("warp")
	_toast("그 자리로!", Color(0.7, 0.9, 1))


func _draw_list(sz: Vector2) -> void:
	list_rows = []
	var box := Rect2(sz * 0.1, sz * 0.8)
	hud.draw_rect(box, Color(0.07, 0.09, 0.11, 0.95))
	hud.draw_rect(box, Color(1, 1, 1, 0.35), false, 2.0)
	var x := box.position.x + 24 * u
	var w := box.size.x - 48 * u
	var y := box.position.y + 34 * u
	var gc := _group_count()
	var head := "보낸 지적 처리 상태"
	for g: Array in GROUPS:
		if int(gc.get(g[0], 0)) > 0: head += "   ·   %s %d" % [String(g[3]), int(gc[g[0]])]
	_txt(head, Vector2(x, y), 20, Color(1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, w)
	y += 16 * u
	var rows: Array = []                       # ["h", 묶음] 또는 ["p", 핀, 번호]
	for g: Array in GROUPS:
		var any := false
		for i in store.pins.size():
			var p := store.pins[i]
			if store.group_of(p) != g[0]: continue
			if not any: rows.append(["h", g]); any = true
			rows.append(["p", p, i + 1])
	if rows.is_empty():
		_txt("아직 지적이 없어요", Vector2(x, y + 40 * u), 18, Color(1, 1, 1, 0.6))
	var line := 30.0 * u
	var fit := int((box.end.y - 50 * u - y) / line)
	list_scroll = clampi(list_scroll, 0, maxi(0, rows.size() - fit))
	for j in range(list_scroll, mini(rows.size(), list_scroll + fit)):
		var r: Array = rows[j]
		y += line
		if r[0] == "h":
			var g2: Array = r[1]
			_txt(String(g2[1]), Vector2(x, y), 17, g2[2], HORIZONTAL_ALIGNMENT_LEFT, w)
			continue
		var p2: Dictionary = r[1]
		var rr := Rect2(x - 8 * u, y - line * 0.72, w + 16 * u, line)
		if rr.has_point(hud.get_local_mouse_position()): hud.draw_rect(rr, Color(1, 1, 1, 0.08))
		list_rows.append([rr, p2])
		var kc: Color = ReviewStore10.KINDS[ReviewStore10.kind_i(String(p2.get("kind", "")))]["col"]
		hud.draw_circle(Vector2(x + 30 * u, y - 6 * u), 5 * u, kc)
		_txt("%d" % int(r[2]), Vector2(x, y), 15, Color(1, 1, 1, 0.6))
		var t := String(p2.get("text", ""))
		if t == "": t = String(p2.get("kind_name", ""))
		var s := "%s   [%s]" % [t, String(p2.get("chunk", ""))]
		var rp := store.reply_of(p2)
		if rp != "": s += "   →  " + rp
		if fresh.has(p2["id"]): s = "새 답!  " + s
		var col := Color(1, 1, 1, 0.9) if store.group_of(p2) != "closed" else Color(1, 1, 1, 0.45)
		_txt(s, Vector2(x + 44 * u, y), 16, col, HORIZONTAL_ALIGNMENT_LEFT, w - 44 * u)
	var more := "   ·   휠로 더 보기" if rows.size() > fit else ""
	_txt("줄을 누르면 그 지적을 꽂던 자리로   ·   L 닫기" + more, Vector2(sz.x * 0.5, box.end.y - 18 * u), 15, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, sz.x)


# ------------------------------------------------------------------ 3D 핀
func _marker(p: Dictionary) -> void:
	var old: Node3D = markers.get(p["id"])
	if old: old.queue_free()
	markers.erase(p["id"])
	var st := store.status_of(p)
	if st == "closed" or st == "gone": return
	var at: Array = p["at"]
	var nr: Array = p.get("normal", [0, 0, 1])
	var pos := Vector3(float(at[0]), float(at[2]), -float(at[1]))
	var n := Vector3(float(nr[0]), float(nr[2]), -float(nr[1])).normalized()
	if n.length() < 0.5: n = Vector3.UP
	var col: Color = ReviewStore10.KINDS[ReviewStore10.kind_i(String(p.get("kind", "")))]["col"]
	if st == "fixed": col = Color(0.3, 1.0, 0.45)
	var root := Node3D.new()
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	root.transform = Transform3D(Basis(x, n, x.cross(n)), pos)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	var stick := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.016; cm.bottom_radius = 0.004; cm.height = 0.5; cm.radial_segments = 6
	stick.mesh = cm
	stick.position.y = 0.25
	stick.material_override = mat
	stick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stick)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1 if st != "fixed" else 0.14
	sm.height = sm.radius * 2.0
	sm.radial_segments = 12; sm.rings = 6
	head.mesh = sm
	head.position.y = 0.5 + sm.radius * 0.6
	head.material_override = mat
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)
	var lb := Label3D.new()
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font = font
	lb.font_size = 32
	lb.fixed_size = true
	lb.pixel_size = 0.0011
	lb.outline_size = 8
	lb.modulate = col
	lb.no_depth_test = true
	lb.visibility_range_end = 25.0
	var txt := String(p.get("text", ""))
	if txt.length() > 18: txt = txt.substr(0, 17) + "…"
	lb.text = ("고쳤대요! " if st == "fixed" else ("하는 중 " if st == "doing" else "")) + (txt if txt != "" else String(p.get("kind_name", "")))
	lb.position.y = 0.5 + 0.34
	root.add_child(lb)
	if marker_root.is_inside_tree(): marker_root.add_child(root)
	else: marker_root.add_child.call_deferred(root)
	markers[p["id"]] = root


# ------------------------------------------------------------------ 보내기
func _send() -> void:
	if send_thread != null:
		_toast("보내는 중이에요…", Color(1, 1, 1, 0.8)); return
	_save_cells()
	_toast("지적 보내는 중…", Color(0.7, 0.9, 1), 2.0)
	var script := ProjectSettings.globalize_path("res://tools/review/send.sh")
	var repo := ProjectSettings.globalize_path("res://")
	send_out = []
	send_thread = Thread.new()
	send_thread.start(func() -> void:
		send_code = OS.execute("bash", [script, store.dir, repo], send_out, true))


func _send_done() -> void:
	var txt := "\n".join(send_out).strip_edges()
	var last := txt.get_slice("\n", txt.get_slice_count("\n") - 1) if txt != "" else ""
	if send_code == 0:
		var n := store.pins.size()
		store.mark_sent()
		sfx.play("send")
		_toast("보냈어요!  %s" % last, Color(0.5, 1, 0.7), 6.0)
		DisplayServer.clipboard_set("지적 보냈어 (%d개, 깃 가지 review-pins) — tools/review/pins.py 로 읽어 줘" % n)
		_toast("채팅에 붙여넣을 한 줄을 복사해 뒀어요", Color(1, 1, 1, 0.8), 6.0)
	else:
		sfx.play("err")
		_toast("못 보냈어요: %s" % last, Color(1, 0.55, 0.45), 8.0)
		_toast("(지적은 %s 에 그대로 있어요)" % store.dir, Color(1, 1, 1, 0.75), 8.0)
	print("[review] 보내기 %d\n%s" % [send_code, txt])


# ------------------------------------------------------------------ 화면 글씨
func _toast(s: String, col: Color, life := 3.0) -> void:
	toasts.append({"s": s, "col": col, "t": 0.0, "life": life})
	if toasts.size() > 6: toasts.pop_front()


func _txt(s: String, at: Vector2, fs: float, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := int(fs * u)
	var x := at.x - (w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else (w if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	hud.draw_string(font, Vector2(x + 1.5, at.y + 1.5), s, align, w, f, Color(0, 0, 0, col.a * 0.75))
	hud.draw_string(font, Vector2(x, at.y), s, align, w, f, col)


func _draw_hud() -> void:
	var sz := hud.size
	var c := sz * 0.5
	if mode == "wait":
		_txt("마을 짓는 중…", Vector2(c.x, sz.y * 0.9), 20, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		return
	if mode == "list":
		_draw_list(sz)
		return
	# 조준점 + 보는 곳
	if mode == "walk":
		var ok := not aim.is_empty()
		hud.draw_arc(c, 7 * u, 0, TAU, 24, Color(0, 0, 0, 0.6), 3.5 * u)
		hud.draw_arc(c, 7 * u, 0, TAU, 24, Color(1, 1, 1, 0.95) if ok else Color(1, 1, 1, 0.3), 1.6 * u)
		hud.draw_circle(c, 1.5 * u, Color(1, 1, 1, 0.9))
		if ok and focus.is_empty():
			_txt("%s   ·   %.0f m" % [aim["say"], float(aim["dist"])], Vector2(c.x, c.y + 44 * u), 16, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# 기존 핀 카드
	if not focus.is_empty() and mode == "walk":
		var st := store.status_of(focus)
		var kc: Color = ReviewStore10.KINDS[ReviewStore10.kind_i(String(focus.get("kind", "")))]["col"]
		var y := c.y + 48 * u
		_txt("%s   %s" % [focus.get("kind_name", ""), focus.get("say", "")], Vector2(c.x, y), 17, kc, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		if String(focus.get("text", "")) != "":
			y += 26 * u
			_txt("“%s”" % focus["text"], Vector2(c.x, y), 19, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		y += 26 * u
		if st == "fixed":
			_txt("고쳤대요: %s" % store.reply_of(focus), Vector2(c.x, y), 17, Color(0.4, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			y += 26 * u
			_txt("Y 맞음, 고쳐짐   ·   N 아직 이상함   ·   X 지우기", Vector2(c.x, y), 16, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		else:
			if st == "doing": _txt("하는 중: %s" % store.reply_of(focus), Vector2(c.x, y), 17, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			else: _txt("X 지우기", Vector2(c.x, y), 16, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# 오른쪽: 점수판(작은 지도 밑)
	if mode != "map":
		var x1 := sz.x - 16 * u
		var w := 250 * u
		var y2 := 16 * u + 250 * u + 26 * u
		var score := int(store.state["score"])
		hud.draw_rect(Rect2(sz.x - 16 * u - w, 16 * u + 250 * u, w, 172 * u), Color(0.07, 0.09, 0.11, 0.7))
		x1 -= 8 * u
		_txt("「%s」" % ReviewStore10.rank_of(score), Vector2(x1, y2), 18, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, w)
		y2 += 24 * u
		var nx := ReviewStore10.next_rank(score)
		_txt("%d점%s" % [score, ("  (다음 %d)" % int(nx[0])) if nx.size() else ""], Vector2(x1, y2), 15, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, w)
		y2 += 22 * u
		_txt("지적 %d개   ·   걸어본 곳 %d%%" % [_open_count(), int(cover * 100.0)], Vector2(x1, y2), 15, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, w)
		y2 += 22 * u
		if cur_chunk != "":
			var tot := int(world.chunk_cells.get(cur_chunk, 0))
			var seen := int(chunk_seen.get(cur_chunk, 0))
			var s := "조각 %s" % cur_chunk
			if tot > 0: s += "   걸음 %d%%" % int(100.0 * seen / tot)
			if store.stamps.has(cur_chunk): s += "   합격"
			_txt(s, Vector2(x1, y2), 15, Color(0.6, 1, 0.7) if store.stamps.has(cur_chunk) else Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, w)
			y2 += 22 * u
		var gc := _group_count()
		if int(gc.get("fixed", 0)) + int(gc.get("doing", 0)) + int(gc.get("wait", 0)) > 0:
			var parts: Array[String] = []
			if int(gc.get("fixed", 0)) > 0: parts.append("고쳤대요 %d" % int(gc["fixed"]))
			if int(gc.get("doing", 0)) > 0: parts.append("하는 중 %d" % int(gc["doing"]))
			if int(gc.get("wait", 0)) > 0: parts.append("답 기다림 %d" % int(gc["wait"]))
			_txt("  ·  ".join(parts) + "  (L)", Vector2(x1, y2), 15, Color(0.6, 1, 0.7) if int(gc.get("fixed", 0)) > 0 else Color(0.8, 0.88, 1), HORIZONTAL_ALIGNMENT_RIGHT, w)
			y2 += 22 * u
		var un := store.unsent()
		if un > 0:
			_txt("안 보낸 지적 %d개  →  B" % un, Vector2(x1, y2), 15, Color(1, 0.75, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, w)
		if combo >= 2 and clock - last_pin_t < 45.0:
			_txt("연속 %d  (%.0f초 안에 또!)" % [combo, 45.0 - (clock - last_pin_t)], Vector2(x1, y2 + 22 * u), 15, Color(1, 0.6, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, w)
	# 도움말
	if mode == "walk":
		var lines := ["H 도움말"]
		if help_on:
			lines = ["1 이상함   2 뚫림·뜸   3 크기·비례   4 막힘   5 허전   6 좋음",
				"왼쪽 클릭 = 이상함 핀   ·   Z 방금 것 취소",
				"M 큰 지도(눌러서 순간이동)   ·   L 처리 상태 목록   ·   P 조각 합격 도장",
				"B 지적 보내기   ·   H 이 글 접기"]
		for i in lines.size():
			_txt(lines[i], Vector2(18 * u, sz.y - 18 * u - (lines.size() - 1 - i) * 22 * u), 15, Color(1, 1, 1, 0.75))
	elif mode == "map":
		_txt("큰 지도 — 가고 싶은 데를 누르면 순간이동   ·   M 닫기   ·   초록 칸 = 걸어본 곳, 주황 집 = 이야기 장소", Vector2(c.x, sz.y - 22 * u), 16, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# 알림(위로 떠오르며 사라짐). 큰 지도 땐 지도 밑 한 줄로 가리지 않게 쉼
	if mode == "map": return
	var ty := sz.y * 0.3
	for i in range(toasts.size() - 1, -1, -1):
		var t := toasts[i]
		var tt := float(t["t"])
		var life := float(t["life"])
		var a := clampf(tt / 0.15, 0.0, 1.0) * clampf((life - tt) / 0.6, 0.0, 1.0)
		var col: Color = t["col"]
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - tt / 0.2)
		_txt(t["s"], Vector2(c.x, ty - minf(tt, 1.0) * 10 * u), 22 * pop, Color(col.r, col.g, col.b, col.a * a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		ty -= 32 * u


func _open_count() -> int:
	var n := 0
	for p in store.pins:
		if store.status_of(p) in ["new", "doing", "fixed"]: n += 1
	return n


# ------------------------------------------------------------------ 스스로 시험(--review-test=폴더)
func _run_test() -> void:
	var pl := Player10.shared
	DirAccess.make_dir_recursive_absolute(auto_test)
	await get_tree().create_timer(2.0).timeout
	pl.pitch = deg_to_rad(-8.0)
	await get_tree().create_timer(0.5).timeout
	await _shot("1_walk")
	_start_pin(1)
	await get_tree().create_timer(1.0).timeout
	p_edit.text = "시험: 여기 벽이 떠 보임"
	await _shot("2_edit")
	_commit()
	await get_tree().create_timer(0.5).timeout
	pl.yaw += 0.6
	await get_tree().create_timer(0.5).timeout
	_start_pin(5)
	await get_tree().create_timer(0.8).timeout
	_commit()
	await get_tree().create_timer(0.6).timeout
	await _shot("3_after")
	_stamp()
	_map_big(true)
	await get_tree().create_timer(0.6).timeout
	await _shot("4_map")
	_warp(Vector2(world.box.get_center().x, world.box.get_center().y))
	await get_tree().create_timer(1.0).timeout
	for i in 8:
		pl.yaw += TAU / 8.0
		pl.pitch = deg_to_rad(6.0)
		await get_tree().create_timer(0.3).timeout
		print("[review] 보는 곳 %d: %s" % [i, aim.get("say", "(허공)")])
		if i == 3:
			_start_pin(2)
			await get_tree().create_timer(0.8).timeout
			_commit()
	await _shot("5_warp")
	if OS.get_environment("HARE_REVIEW_REMOTE") != "":      # 시험은 진짜 저장소로 올리지 않음(버릴 곳을 줬을 때만 보내기까지)
		_send()
		while send_thread != null: await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await _shot("6_sent")
	if store.pins.size() >= 2:                              # 처리 상태 목록: 가짜 답 둘(파일은 안 씀) → L 목록 → 첫 줄 눌러 그 자리로
		store.fixed[store.pins[0]["id"]] = {"status": "fixed", "note": "시험 답: 벽을 내림", "_hash": "t1"}
		store.fixed[store.pins[1]["id"]] = {"status": "doing", "note": "시험 답: 보는 중", "_hash": "t2"}
		_announce_replies()
		if mode == "map": _map_big(false)
		_list(true)
		await get_tree().create_timer(0.6).timeout
		await _shot("7_list")
		_goto_pin(store.pins[0])
		await get_tree().create_timer(1.0).timeout
		await _shot("8_goto")
		store.fixed.erase(store.pins[0]["id"]); store.fixed.erase(store.pins[1]["id"])
		store.state.erase("seen_replies")
	_save_cells()
	print("[review] 시험 끝: 지적 %d, 점수 %d" % [store.pins.size(), int(store.state["score"])])
	get_tree().quit()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(auto_test.path_join(n + ".png"))


## 글 상자가 키를 먹는 동안 떼진 이동 키가 '눌림'으로 남던 것(지적 뒤 저절로 왼쪽으로 감, 2026-12-13) — 열 때·닫을 때 모두 풂
func _release_moves() -> void:
	for a: String in ["move_left", "move_right", "move_forward", "move_back", "run", "jump", "crouch"]:
		if InputMap.has_action(a): Input.action_release(a)


## 시야 지적: 화면을 13×7 광선으로 훑어 보이는 것(집·길·옹벽·땅·마감 조각) 이름을 가까운 순으로 모음(같은 이름은 한 번, 화면에서 차지한 칸 수 함께)
func _view_list(pl: Player10) -> Array:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return []
	var vs := get_viewport().get_visible_rect().size
	var acc := {}
	var sp := pl.get_world_3d().direct_space_state
	for iy in 7:
		for ix in 13:
			var sc := Vector2((ix + 0.5) / 13.0 * vs.x, (iy + 0.5) / 7.0 * vs.y)
			var from := cam.project_ray_origin(sc)
			var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(sc) * 120.0)
			q.exclude = _skip()
			var h := sp.intersect_ray(q)
			if h.is_empty(): continue
			var d := _describe(h, from)
			var key: String = d["say"]
			if not acc.has(key):
				var p: Vector3 = d["pos"]
				acc[key] = {"say": key, "cells": 0, "dist": snappedf(float(d["dist"]), 0.1), "at": _d3(p)}
			acc[key]["cells"] = int(acc[key]["cells"]) + 1
	var out: Array = acc.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	return out

extends Node
## Dev verification harness. One launch runs a whole spec:
##   godot --path . --resolution 1280x720 <scene> -- --harness=res://tools/specs/x.json --out=/abs/dir
## Spec (JSON):
##   { "settle": 30, "time_scale": 3,
##     "shots":  [ {"name", "pos":[x,y,z] (feet), "yaw", "pitch", "rail_t"?, "scene"?: {Game.set_scene patch}} ],
##     "routes": [ {"name", "start":[x,y,z], "points":[[x,y,z],...], "tol":0.7, "timeout":90, "run":true, "mode"?: "walk"|"explore", "scene"?: {...}} ],
##     "anchors": true, "min_fps": 45, "dump": false,
##     "density": {"max_gap": 45, "reach": 12, "paths": [{"name", "points": [[x,z],...]}], "routes": true} }
## Shot extras: "photo": "<expected id>" presses the shutter (Album.try_photo) before the capture;
## "overlay": "album"|"map" opens that screen for the capture; "after_routes": true defers the shot past the walks.
## Writes <out>/sheet.png (2-column contact sheet), <out>/<shot>.png, <out>/report.txt and prints a
## summary line "HARNESS pass=N fail=M". Exit code 0 when everything passed, 1 otherwise.

var spec: Dictionary
var out_dir := ""
var _report: PackedStringArray = []
var _fails := 0
var _passes := 0
var _thumbs: Array[Image] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--harness="): path = a.substr(10)
		elif a.begins_with("--out="): out_dir = a.substr(6)
		elif a == "--bg": _bg()
		elif a == "--bgtop": _bgtop()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("harness: cannot open spec " + path)
		get_tree().quit(2)
		return
	spec = JSON.parse_string(f.get_as_text())
	if out_dir == "": out_dir = OS.get_user_data_dir() + "/harness"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()

## --bg: 최소화 + 포커스 없음. 최소화된 창은 macOS가 그리기를 멈출 때가 있어 샷이 전부 같은 장면이 됨 → check.sh 는 --bgtop 을 씀.
func _bg() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)

## --bgtop: 속도 잴 때. 창은 보이게 두고(최소화하면 작게 그려 속도가 틀림) 포커스만 안 가져감. 맨 위 고정은 카메라가 안 움직여서 뺌.
func _bgtop() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)

var _forced := 0   # 창이 가려져(다른 창·다른 데스크톱·최소화) Godot이 그리기를 건너뛴 프레임 수

## 창이 안 보이면 Godot은 그리기를 통째로 건너뜀 → 샷이 전부 첫 장면이 됨. 그런 프레임은 직접 그리게 함.
func _frames(n: int) -> void:
	for i in n:
		var d0 := Engine.get_frames_drawn()
		await get_tree().process_frame
		if Engine.get_frames_drawn() == d0:
			RenderingServer.force_draw(false)
			_forced += 1

func _line(ok: bool, s: String) -> void:
	if ok: _passes += 1
	else: _fails += 1
	_report.append(("PASS  " if ok else "FAIL  ") + s)

func _note(s: String) -> void:
	_report.append("      " + s)

func _player() -> Node:
	return Game.player

func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

func _run() -> void:
	await _frames(int(spec.get("settle", 30)))
	var pl := _player()
	if pl == null:
		_line(false, "no player in scene")
		_finish()
		return
	if spec.get("anchors", false): _check_anchors()
	if spec.get("dump", false): _dump()
	for s: Dictionary in spec.get("shots", []):
		if not s.get("after_routes", false): await _shot(s)
	if spec.get("routes", []).size() > 0:
		Engine.time_scale = float(spec.get("time_scale", 3.0))
		Engine.max_physics_steps_per_frame = 16
		for r: Dictionary in spec.get("routes", []):
			await _route(r)
		Engine.time_scale = 1.0
	for s: Dictionary in spec.get("shots", []):
		if s.get("after_routes", false): await _shot(s)
	if spec.has("density"): _density(spec.density)
	_finish()

# ------------------------------------------------------------------ shots
func _shot(s: Dictionary) -> void:
	var pl := _player()
	if s.has("rail_t"):
		for n in get_tree().root.find_children("*", "Railway", true, false):
			n.set("t", float(s.rail_t))
	if s.has("scene"):
		Game.set_scene(s.scene)
	await _use(s)
	UI.caption_lbl.modulate.a = 0.0   # a previous shot's photo caption must not linger
	if s.has("open_doors"):
		get_tree().call_group("secret_door", "set_open", bool(s.open_doors), true)
	pl.place(_v3(s.pos))
	pl.yaw = deg_to_rad(float(s.get("yaw", 0.0)))
	pl.pitch = deg_to_rad(float(s.get("pitch", 0.0)))
	await _frames(25)
	if s.has("photo"):
		var got: String = await Album.try_photo()
		_line(got == str(s.photo), "photo %-14s %s" % [s.name, ("got " + got) if got != "" else "nothing framed (want %s)" % s.photo])
		await _frames(8)
	if s.has("overlay"):
		Album.show_overlay(str(s.overlay))
		await _frames(4)
	_perf_flags()
	var vr := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	var t0 := Time.get_ticks_usec()
	await _frames(20)
	var cpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu()
	var gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(vr)
	var fps := 20.0 / maxf((Time.get_ticks_usec() - t0) / 1e6, 0.001)
	var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, s.name])
	var th := img.duplicate() as Image
	th.resize(640, 360, Image.INTERPOLATE_BILINEAR)
	_thumbs.append(th)
	if s.has("overlay"): Album.hide_overlay()
	var min_fps := float(spec.get("min_fps", 0.0))
	var info := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_line(fps >= min_fps, "shot %-14s fps %5.1f  draws %d  tris %dk  cpu %.1fms gpu %.1fms  proc %.1fms phys %.1fms" % [s.name, fps, info, prims / 1000, cpu_ms, gpu_ms, proc_ms, phys_ms])

## 원인 재기용 끄기 스위치(CHECK_ARGS 로 넘김): --perf-noshadow 해 그림자 끔, --perf-scale=0.25 낮은 해상도.
func _perf_flags() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--perf-noshadow":
			for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				(l as DirectionalLight3D).shadow_enabled = false
		elif a == "--perf-nossao" or a == "--perf-nopost":
			for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
				var e: Environment = (we as WorldEnvironment).environment
				e.ssao_enabled = false
				if a == "--perf-nopost":
					e.glow_enabled = false
					e.fog_enabled = false
		elif a.begins_with("--perf-metalfx="):   # 애플 업스케일: 낮게 그리고 키움
			get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
			get_viewport().scaling_3d_scale = float(a.substr(15))
		elif a.begins_with("--perf-softq="):   # 부드러운 그림자 거르기 품질 0~5
			RenderingServer.directional_soft_shadow_filter_set_quality(int(a.substr(13)))
		elif a.begins_with("--perf-scale="):
			get_viewport().scaling_3d_scale = float(a.substr(13))


func _sheet() -> void:
	if _thumbs.is_empty(): return
	var cols := 2
	var rows := int(ceil(_thumbs.size() / float(cols)))
	var sheet := Image.create(640 * cols, 360 * rows, false, _thumbs[0].get_format())
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in _thumbs.size():
		sheet.blit_rect(_thumbs[i], Rect2i(0, 0, 640, 360), Vector2i((i % cols) * 640, (i / cols) * 360))
	sheet.save_png(out_dir + "/sheet.png")

# ------------------------------------------------------------------ walk bot
## "use": {"id": true/false} → 문·스위치·꼭지 상태를 바로 맞춤(찍기·걷기 전에)
func _use(c: Dictionary) -> void:
	if not c.has("use"): return
	var want: Dictionary = c.use
	var seen := 0
	for n: Node in get_tree().get_nodes_in_group("usable"):
		if want.has(n.get("id")):
			n.call("set_state", bool(want[n.get("id")]), true)
			seen += 1
	if seen < want.size(): _note("use: %d of %d ids found" % [seen, want.size()])
	await get_tree().physics_frame


func _route(r: Dictionary) -> void:
	var pl := _player()
	var pts: Array = r.points
	if r.has("scene"):
		Game.set_scene(r.scene)
	var tol := float(r.get("tol", 0.7))
	var timeout := float(r.get("timeout", 120.0))
	await _use(r)
	if r.has("open_doors"):   # 문 장치가 있는 길: 걷기 전에 문을 열어 둠(true) 또는 닫아 둠(false)
		get_tree().call_group("secret_door", "set_open", bool(r.open_doors), true)
	pl.place(_v3(r.start))
	pl.pitch = 0.0
	await _frames(5)
	var t := 0.0
	var idx := 0
	var last_prog_t := 0.0
	var best := INF
	var ok := true
	var why := ""
	var mode_keep = pl.get("mode")
	var step_keep = pl.get("step_h")
	if pl.has_method("set_mode"): pl.call("set_mode", String(r.get("mode", "explore")))   # 걷는 빠르기: 기본 둘러보기(검사 시간), "walk" 면 실제 걷기
	pl.set("bot_run", bool(r.get("run", true)))
	pl.set("step_h", float(r.get("step_h", 0.36)))   # 실제 게임 턱 높이로 검사
	var floor_y: float = _v3(r.start).y
	while idx < pts.size():
		var target := _v3(pts[idx])
		var low := minf(floor_y, target.y)
		var p: Vector3 = pl.global_position
		var d := Vector2(target.x - p.x, target.z - p.z)
		if d.length() < tol and absf(target.y - p.y) < 1.2:
			idx += 1
			floor_y = target.y
			best = INF
			last_prog_t = t
			continue
		pl.yaw = atan2(-d.x, -d.y)
		pl.set("bot_input", Vector2(0, -1))
		await get_tree().physics_frame
		t += get_physics_process_delta_time() * Engine.time_scale
		if d.length() < best - 0.25:
			best = d.length()
			last_prog_t = t
		if t - last_prog_t > 4.0:
			ok = false
			why = "stuck at (%.1f, %.1f, %.1f) heading to wp %d (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z, idx, target.x, target.y, target.z]
			break
		if p.y < low - 3.0:
			ok = false
			why = "fell to y %.1f near (%.1f, %.1f)" % [p.y, p.x, p.z]
			break
		if t > timeout:
			ok = false
			why = "timeout at wp %d" % idx
			break
	pl.set("bot_input", null)
	pl.set("bot_run", false)
	if mode_keep != null and pl.has_method("set_mode"): pl.call("set_mode", mode_keep)
	elif step_keep != null: pl.set("step_h", step_keep)
	_line(ok, "route %-14s %s" % [r.name, ("%.0fs game time, %d waypoints" % [t, pts.size()]) if ok else why])

# ------------------------------------------------------------------ anchors
func _check_anchors() -> void:
	var space := get_viewport().world_3d.direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	for a: Node3D in get_tree().get_nodes_in_group("anchor"):
		var p := a.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 1.5, 0))
		var hit := space.intersect_ray(q)
		var floor_ok := not hit.is_empty() and absf(hit.position.y - p.y) < 0.4
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = cap
		sq.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
		var blocked := space.intersect_shape(sq, 4).filter(func(h: Dictionary) -> bool: return not (h.collider is CharacterBody3D))
		var ok := floor_ok and blocked.is_empty()
		var why := ""
		if not floor_ok: why = "no floor (hit %s)" % ("none" if hit.is_empty() else "%.2f" % hit.position.y)
		elif not blocked.is_empty(): why = "inside geometry"
		_line(ok, "anchor %-18s %s" % [a.get("anchor_name"), why])
	for it: Node3D in get_tree().get_nodes_in_group("interactable"):
		# something walkable within radius+1 of the interactable
		var p := it.global_position
		var found := false
		for ang in 12:
			var dir := Vector3(cos(ang * TAU / 12), 0, sin(ang * TAU / 12))
			var probe := p + dir * 1.0
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(probe + Vector3(0, 1.0, 0), probe - Vector3(0, 2.5, 0)))
			if hit.is_empty(): continue
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = cap
			sq.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3(0, 0.95, 0))
			if space.intersect_shape(sq, 2).filter(func(h: Dictionary) -> bool: return not (h.collider is CharacterBody3D)).is_empty():
				found = true
				break
		_line(found, "interact %-16s %s" % [it.get("id"), "" if found else "no standable spot within 1 m"])

# ------------------------------------------------------------------ walk_density (DESIGN_WALK §5)
## Along each path, the longest stretch with no discovery or interactable within `reach` must stay under max_gap.
func _density(cfg: Dictionary) -> void:
	var max_gap := float(cfg.get("max_gap", 45.0))
	var reach := float(cfg.get("reach", 12.0))
	var marks: Array[Vector2] = []
	for g: String in ["discovery", "interactable"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			if g == "discovery" and n.get("kind") == "place": continue
			marks.append(Vector2(n.global_position.x, n.global_position.z))
	var paths: Array = cfg.get("paths", []).duplicate()
	if cfg.get("routes", false):
		for r: Dictionary in spec.get("routes", []):
			var pts: Array = [[r.start[0], r.start[2]]]
			for q: Array in r.points: pts.append([q[0], q[2]])
			paths.append({"name": r.name, "points": pts})
	for path: Dictionary in paths:
		var poly: Array[Vector2] = []
		for q: Array in path.points: poly.append(Vector2(float(q[0]), float(q[1])))
		var walked := 0.0
		var last := 0.0         # distance at the last covered sample (start counts as covered by the previous path)
		var worst := 0.0
		var worst_at := Vector2.ZERO
		for i in range(1, poly.size()):
			var a := poly[i - 1]; var b := poly[i]
			var l := a.distance_to(b)
			var k := 0.0
			while k < l:
				var p := a.lerp(b, k / l)
				var cov := false
				for m in marks:
					if m.distance_squared_to(p) < reach * reach:
						cov = true
						break
				if cov:
					last = walked + k
				elif walked + k - last > worst:
					worst = walked + k - last
					worst_at = p
				k += 1.0
			walked += l
		_line(worst <= max_gap, "density %-12s %.0f m walked, longest gap %.0f m%s" % [path.name, walked, worst, "" if worst <= max_gap else " ending near (%.0f, %.0f)" % [worst_at.x, worst_at.y]])

## prints every anchor / interactable / discovery position (for placing new content)
func _dump() -> void:
	for g: String in ["anchor", "interactable", "discovery"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			var p := n.global_position
			var nm = n.get("anchor_name") if g == "anchor" else n.get("id")
			_note("%s %-22s (%.1f, %.2f, %.1f)" % [g, nm, p.x, p.y, p.z])

func _finish() -> void:
	_sheet()
	var head := "HARNESS pass=%d fail=%d" % [_passes, _fails]
	_report.insert(0, head)
	if _forced > 0:
		_report.insert(1, "      창이 가려져 직접 그린 프레임 %d (이때 fps는 참고만)" % _forced)
	var f := FileAccess.open(out_dir + "/report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_report) + "\n")
	f.close()
	print("\n".join(_report))
	get_tree().quit(0 if _fails == 0 else 1)

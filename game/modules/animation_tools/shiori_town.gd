extends Node3D
## 시오리 최종 확인 영상: 마을(Main.tscn)을 띄우고 +17 골목(마감 구역)에서 서기 → 걷기 → 멈춰 둘러보기 → 멀어지기.
## godot --path . --write-movie /tmp/st/f.png --fixed-fps 30 --resolution 1600x900 res://modules/animation_tools/ShioriTown.tscn -- --notitle
## 마을이 다 서면 "[shiori] start N" 을 찍음 → 그 프레임부터 씀.
## 길: pace_paths main:12 (L17 골목) 의 한 토막, 언리얼 cm.
const PATH := [Vector3(14400, -13589, 1700), Vector3(14100, -13735, 1700), Vector3(13800, -13986, 1700), Vector3(13500, -14268, 1700), Vector3(13200, -14462, 1700), Vector3(12900, -14512, 1700)]
const SKY := "fox"
const SPD := 0.95

var main: Node
var cam: Camera3D
var f: Figure10
var pts: Array[Vector3] = []
var ready_t := -1.0
var t := 0.0
var dist := 0.0          # 길 위 거리(m)
var total := 0.0
var side_sign := 1.0
var fixed_cam := Vector3.ZERO

## look 에서 want 로 광선: 벽에 막히면 벽 앞 25 cm 로 당김
func _clear(look: Vector3, want: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(look, want)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return want
	var hp: Vector3 = h["position"]
	return hp + (look - want).normalized() * 0.25

func _room(look: Vector3, d: Vector3) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(look, look + d * 4.0))
	return 4.0 if h.is_empty() else look.distance_to(h["position"])

func _ready() -> void:
	main = (load("res://modules/story/Main.tscn") as PackedScene).instantiate()
	add_child(main)
	cam = Camera3D.new(); cam.fov = 50.0; cam.near = 0.05; add_child(cam)

func _ground(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 6, 0), p - Vector3(0, 10, 0))
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return Vector3(p.x, float(h["position"].y), p.z) if not h.is_empty() else p

func _at(d: float) -> Array:          # 거리 d 의 [자리, 방향]
	var acc := 0.0
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		if d <= acc + seg or i == pts.size() - 2:
			var u := clampf((d - acc) / seg, 0.0, 1.0)
			var dir := (pts[i + 1] - pts[i]); dir.y = 0
			return [_ground(pts[i].lerp(pts[i + 1], u)), dir.normalized()]
		acc += seg
	return [pts[-1], Vector3.FORWARD]

func _setup() -> void:
	for n in get_tree().root.find_children("Director", "", true, false):
		if n.has_method("apply_sky"):
			n.set_process(false)
			var sk: Dictionary = n.get("skies")
			if sk.has(SKY): n.call("apply_sky", sk[SKY])
			var rm = n.get("rain_mm")
			if rm is Node3D: (rm as Node3D).visible = false
			for fg: Node in n.get("figs").values(): (fg as Node3D).visible = false
	for g in ["rain_amount", "rain_wet", "rain_puddle"]: RenderingServer.global_shader_parameter_set(g, 0.0)
	for p: Vector3 in PATH: pts.append(U.p([p.x, p.y, p.z]))
	for i in range(pts.size() - 1): total += pts[i].distance_to(pts[i + 1])
	f = Figure10.new(); add_child(f)
	f.build("shiori", {"h": 158})
	var a := _at(0.0)
	f.global_position = a[0]
	f.face_dir(a[1], 10.0, 100.0)
	print("[shiori] start ", Engine.get_frames_drawn(), " 길 ", total)

func _process(dt: float) -> void:
	var grade = main.get("director").get("grade") if main.get("director") != null else null
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):   # 가운데 점·자막·UI 끔, 필름 색 층만 남김
		var keep: bool = grade != null and (n as Node).is_ancestor_of(grade)
		(n as CanvasLayer).visible = keep
	for n in get_tree().root.find_children("*", "CanvasItem", true, false):    # 층 밖에 바로 붙은 화면 요소(가운데 점 등)도
		if n != grade and (n as CanvasItem).visible:
			(n as CanvasItem).visible = false
	for n in get_tree().get_nodes_in_group("hud_fallback"): (n as CanvasItem).visible = false
	for n in get_tree().get_nodes_in_group("ui_menus"): if n is CanvasItem: (n as CanvasItem).visible = false
	if ready_t < 0.0:
		var town: Node = main.get("town")
		if town != null and main.get("director") != null and (main.get("director") as Node).get("story") is Dictionary and not ((main.get("director") as Node).get("story") as Dictionary).is_empty() and get_tree().get_nodes_in_group("figures").size() >= 0 and t > 8.0:
			_setup(); ready_t = t
		t += dt
		return
	t += dt
	var s := t - ready_t
	# 0~1.5 s 는 자리 잡기(안 씀). 1.5~6.5 서서 둘러보기, 6.5~14.5 걷기, 14.5~21 멈춰 둘러보기, 21~27 멀어지기
	var spd := 0.0
	if (s > 6.5 and s < 14.5) or (s > 21.0):
		spd = SPD
	dist = minf(dist + spd * dt, total - 0.5)
	var a := _at(dist)
	f.place_at(a[0], spd, dt)
	f.face_dir(a[1], dt)
	var fp: Vector3 = a[0]
	var fwd: Vector3 = a[1]
	var side := fwd.cross(Vector3.UP).normalized()
	var want: Vector3
	var look: Vector3
	if s < 6.5:                          # 앞에서 몸 전체
		want = fp + fwd * 3.2 + side * 0.6 + Vector3(0, 1.25, 0); look = fp + Vector3(0, 0.9, 0)
	elif s < 14.5:                       # 옆에서 따라가며(트인 쪽)
		if absf(s - 6.5) < dt * 1.5:
			side_sign = 1.0 if _room(fp + Vector3(0, 1.2, 0), side) >= _room(fp + Vector3(0, 1.2, 0), -side) else -1.0
		side *= side_sign
		want = fp + side * 3.0 + fwd * 0.8 + Vector3(0, 1.2, 0); look = fp + Vector3(0, 0.85, 0)
	elif s < 21.0:                       # 가까이 위반신
		want = fp + fwd * 1.5 - side * 0.5 + Vector3(0, 1.45, 0); look = fp + Vector3(0, 1.3, 0)
	else:                                # 앞에 세운 카메라로 걸어옴(주인공 눈높이)
		if absf(s - 21.0) < dt * 1.5:
			var ahead: Array = _at(minf(dist + 7.5, total - 0.5))
			fixed_cam = (ahead[0] as Vector3) + Vector3(0, 1.5, 0)
		want = fixed_cam; look = fp + Vector3(0, 1.05, 0)
	want = _clear(look, want)
	var cut := absf(s - 6.5) < dt or absf(s - 14.5) < dt or absf(s - 21.0) < dt or s < 0.1
	cam.global_position = want if cut else cam.global_position.lerp(want, clampf(dt * 3.0, 0, 1))
	cam.look_at(look)
	cam.make_current()
	if s > 27.0:
		get_tree().quit()
